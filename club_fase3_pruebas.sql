-- Proyecto BDA - Problema 3: Sistema de gestion de un club deportivo
-- Fase III: pruebas del esquema objeto-relacional (ejecutar despues de club_fase3_objetos.sql)

SET ECHO OFF
SET FEEDBACK ON
SET PAGESIZE 100
SET LINESIZE 120
SET DEFINE OFF
SET SERVEROUTPUT ON

COLUMN nombre FORMAT A22
COLUMN apellido FORMAT A12
COLUMN ciudad FORMAT A10
COLUMN telefono FORMAT A12
COLUMN dia FORMAT A4
COLUMN miembro FORMAT A18
COLUMN entrenador FORMAT A14
COLUMN instalacion FORMAT A18
COLUMN object_name FORMAT A18
COLUMN object_type FORMAT A12
COLUMN status FORMAT A8
COLUMN table_name FORMAT A18
COLUMN parent_table_name FORMAT A18
COLUMN parent_table_column FORMAT A14
COLUMN categoria FORMAT A9
COLUMN tabla FORMAT A12
COLUMN hora_inicio FORMAT A11
COLUMN hora_fin FORMAT A8
COLUMN estado FORMAT A10
COLUMN cp FORMAT A6

PROMPT === 1. Compilacion: tipos, cuerpos de tipo y tablas de objetos ===

SELECT object_name, object_type, status
FROM user_objects
WHERE object_type IN ('TYPE', 'TYPE BODY')
  AND object_name IN ('DIRECCION_T', 'TELEFONOS_T', 'MIEMBRO_T', 'ENTRENADOR_T', 'INSTALACION_T',
                      'HORARIO_T', 'HORARIOS_T', 'INSCRIPCION_T', 'INSCRIPCIONES_T', 'CLASE_T', 'RESERVA_T')
ORDER BY object_name, object_type;

SELECT table_name, parent_table_name, parent_table_column
FROM user_nested_tables
WHERE table_name IN ('HORARIOS_NT', 'INSCRIPCIONES_NT')
ORDER BY table_name;

PROMPT === 2. Migracion: mismas filas en el esquema relacional y en el de objetos ===

SELECT 'MIEMBRO' AS tabla, (SELECT COUNT(*) FROM MIEMBRO) AS relacional, (SELECT COUNT(*) FROM MIEMBRO_TAB) AS objetos FROM DUAL
UNION ALL
SELECT 'ENTRENADOR', (SELECT COUNT(*) FROM ENTRENADOR), (SELECT COUNT(*) FROM ENTRENADOR_TAB) FROM DUAL
UNION ALL
SELECT 'INSTALACION', (SELECT COUNT(*) FROM INSTALACION), (SELECT COUNT(*) FROM INSTALACION_TAB) FROM DUAL
UNION ALL
SELECT 'CLASE', (SELECT COUNT(*) FROM CLASE), (SELECT COUNT(*) FROM CLASE_TAB) FROM DUAL
UNION ALL
SELECT 'HORARIOS', (SELECT COUNT(*) FROM HORARIO_CLASE), (SELECT COUNT(*) FROM CLASE_TAB c, TABLE(c.horarios) h) FROM DUAL
UNION ALL
SELECT 'INSCRIPCIONES', (SELECT COUNT(*) FROM INSCRIPCION), (SELECT COUNT(*) FROM CLASE_TAB c, TABLE(c.inscripciones) i) FROM DUAL
UNION ALL
SELECT 'RESERVA', (SELECT COUNT(*) FROM RESERVA), (SELECT COUNT(*) FROM RESERVA_TAB) FROM DUAL;

PROMPT === 3. Objeto incrustado: direccion de cada miembro ===

SELECT m.id_miembro, m.nombre, m.apellido, m.direccion.ciudad AS ciudad, m.direccion.codigo_postal AS cp
FROM MIEMBRO_TAB m
ORDER BY m.id_miembro;

PROMPT === 4. Atributo VARRAY: telefonos de cada miembro ===

SELECT m.id_miembro, m.nombre, t.COLUMN_VALUE AS telefono
FROM MIEMBRO_TAB m, TABLE(m.telefonos) t
WHERE m.id_miembro <= 5
ORDER BY m.id_miembro, t.COLUMN_VALUE;

PROMPT === 5. Atributo tabla anidada: horarios de cada clase ===

SELECT c.id_clase, c.nombre, h.dia_semana AS dia, h.hora_inicio
FROM CLASE_TAB c, TABLE(c.horarios) h
ORDER BY c.id_clase, h.dia_semana;

PROMPT === 6. Tabla anidada con referencias: inscritos de cada clase ===

SELECT c.id_clase, c.nombre, i.miembro.nombre AS miembro, i.fecha_inscripcion
FROM CLASE_TAB c, TABLE(c.inscripciones) i
WHERE c.id_clase IN (101, 103)
ORDER BY c.id_clase, i.fecha_inscripcion, miembro;

PROMPT === 7. Referencias: entrenador de cada clase y reservas con miembro e instalacion ===

SELECT c.id_clase, c.nombre, DEREF(c.entrenador).nombre AS entrenador
FROM CLASE_TAB c
ORDER BY c.id_clase;

SELECT r.id_reserva, r.miembro.nombre AS miembro, r.instalacion.nombre AS instalacion, r.fecha, r.hora_inicio
FROM RESERVA_TAB r
WHERE r.id_reserva <= 1006
ORDER BY r.id_reserva;

PROMPT === 8. Metodos de CLASE_T: inscritos y plazas libres ===

SELECT c.id_clase, c.nombre, c.max_asistentes, c.inscritos() AS inscritos, c.plazas_libres() AS libres
FROM CLASE_TAB c
ORDER BY c.id_clase;

PROMPT === 8b. Comprobacion con la vista V_PLAZAS_CLASE de la Fase I (0 filas = coinciden) ===

SELECT id_clase, inscritos, plazas_libres FROM V_PLAZAS_CLASE
MINUS
SELECT c.id_clase, c.inscritos(), c.plazas_libres() FROM CLASE_TAB c;

PROMPT === 9. Metodos de ENTRENADOR_T y RESERVA_T ===

SELECT e.id_entrenador, e.nombre, e.anios_experiencia, e.categoria() AS categoria
FROM ENTRENADOR_TAB e
ORDER BY e.id_entrenador;

SELECT r.id_reserva, r.hora_inicio, r.duracion_min, r.hora_fin() AS hora_fin
FROM RESERVA_TAB r
WHERE r.id_reserva IN (1001, 1005, 1008, 1010)
ORDER BY r.id_reserva;

PROMPT === 10. Manipulacion con metodos (se deshace al final con ROLLBACK) ===

-- 10A. UPDATE que usa el metodo hora_fin: cancelar reservas pendientes que acaban despues de las 20:00
UPDATE RESERVA_TAB r SET r.estado = 'CANCELADA'
WHERE r.estado = 'PENDIENTE' AND r.hora_fin() > '20:00';

SELECT r.id_reserva, r.estado, r.hora_inicio, r.hora_fin() AS hora_fin
FROM RESERVA_TAB r
WHERE r.id_reserva IN (1004, 1009, 1013);

-- 10B. DELETE que usa el metodo inscritos: borrar las clases sin ningun inscrito
SELECT c.id_clase, c.nombre FROM CLASE_TAB c WHERE c.inscritos() = 0;

DELETE FROM CLASE_TAB c WHERE c.inscritos() = 0;

SELECT COUNT(*) AS clases_tras_borrar FROM CLASE_TAB;

PROMPT === 11. Manipulacion de las colecciones (se deshace al final con ROLLBACK) ===

-- 11A. Insertar un elemento en la tabla anidada de inscripciones
INSERT INTO TABLE(SELECT c.inscripciones FROM CLASE_TAB c WHERE c.id_clase = 103)
VALUES (INSCRIPCION_T((SELECT REF(m) FROM MIEMBRO_TAB m WHERE m.id_miembro = 9), DATE '2026-11-20'));

SELECT c.id_clase, c.inscritos() AS inscritos, c.plazas_libres() AS libres
FROM CLASE_TAB c WHERE c.id_clase = 103;

-- 11B. Modificar y borrar elementos de la tabla anidada de horarios
UPDATE TABLE(SELECT c.horarios FROM CLASE_TAB c WHERE c.id_clase = 101) h
SET h.hora_inicio = '11:00'
WHERE h.dia_semana = 'LUN';

INSERT INTO TABLE(SELECT c.horarios FROM CLASE_TAB c WHERE c.id_clase = 101)
VALUES (HORARIO_T('VIE', '10:00'));

DELETE FROM TABLE(SELECT c.horarios FROM CLASE_TAB c WHERE c.id_clase = 101) h
WHERE h.dia_semana = 'MIE';

SELECT c.id_clase, h.dia_semana AS dia, h.hora_inicio
FROM CLASE_TAB c, TABLE(c.horarios) h
WHERE c.id_clase = 101
ORDER BY h.dia_semana;

-- 11C. Modificar el VARRAY de telefonos desde PL/SQL (en SQL solo se puede sustituir entero)
DECLARE
    v_tel TELEFONOS_T;
BEGIN
    SELECT m.telefonos INTO v_tel FROM MIEMBRO_TAB m WHERE m.id_miembro = 2;
    v_tel.EXTEND;
    v_tel(v_tel.LAST) := '957000111';
    UPDATE MIEMBRO_TAB m SET m.telefonos = v_tel WHERE m.id_miembro = 2;
    DBMS_OUTPUT.PUT_LINE('Telefonos del miembro 2: ' || v_tel.COUNT);
END;
/

SELECT m.id_miembro, t.COLUMN_VALUE AS telefono
FROM MIEMBRO_TAB m, TABLE(m.telefonos) t
WHERE m.id_miembro = 2;

PROMPT === 12. Restricciones del esquema objeto-relacional (todas deben dar error) ===

PROMPT 12A. Clave primaria duplicada en MIEMBRO_TAB (ORA-00001)
INSERT INTO MIEMBRO_TAB VALUES (MIEMBRO_T(1, 'Repetido', 'Prueba', DATE '1990-01-01',
    DIRECCION_T('Calle X', 'Cordoba', 'Cordoba', '14001'), 'ANUAL', TELEFONOS_T()));

PROMPT 12B. Tipo de membresia no valido (ORA-02290)
INSERT INTO MIEMBRO_TAB VALUES (MIEMBRO_T(99, 'Nuevo', 'Prueba', DATE '1990-01-01',
    DIRECCION_T('Calle X', 'Cordoba', 'Cordoba', '14001'), 'SEMANAL', TELEFONOS_T()));

PROMPT 12C. Mas telefonos que el maximo del VARRAY (ORA-22909)
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('1', '2', '3', '4') WHERE id_miembro = 1;

PROMPT 12D. Estado de reserva no valido (ORA-02290)
UPDATE RESERVA_TAB SET estado = 'ANULADA' WHERE id_reserva = 1001;

PROMPT === 13. Referencias colgantes: no hay integridad referencial automatica ===

-- Borrar un miembro con reservas no da error: sus referencias quedan colgantes
DELETE FROM MIEMBRO_TAB WHERE id_miembro = 12;

SELECT r.id_reserva, r.estado FROM RESERVA_TAB r WHERE r.miembro IS DANGLING;

ROLLBACK;

PROMPT === 14. Estado final tras ROLLBACK ===

SELECT (SELECT COUNT(*) FROM MIEMBRO_TAB) AS miembros,
       (SELECT COUNT(*) FROM CLASE_TAB) AS clases,
       (SELECT COUNT(*) FROM RESERVA_TAB) AS reservas,
       (SELECT COUNT(*) FROM RESERVA_TAB r WHERE r.miembro IS DANGLING) AS colgantes
FROM DUAL;
