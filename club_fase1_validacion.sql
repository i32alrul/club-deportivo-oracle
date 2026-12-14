-- Proyecto BDA - Problema 3: Sistema de gestion de un club deportivo
-- Fase I: consultas de prueba y validacion (ejecutar despues de club_fase1_creacion.sql)

-- Formato de la salida: columnas estrechas y sin cortes de pagina dentro de una tabla
SET PAGESIZE 100
SET LINESIZE 120
COLUMN tabla FORMAT A14
COLUMN nombre FORMAT A20
COLUMN apellido FORMAT A12
COLUMN clase FORMAT A20
COLUMN instalacion FORMAT A20

-- ===== A. Control de la carga =====

-- A1. Filas por tabla
PROMPT A1. Filas por tabla
SELECT 'MIEMBRO' AS tabla, COUNT(*) AS filas FROM MIEMBRO
UNION ALL SELECT 'ENTRENADOR', COUNT(*) FROM ENTRENADOR
UNION ALL SELECT 'CLASE', COUNT(*) FROM CLASE
UNION ALL SELECT 'HORARIO_CLASE', COUNT(*) FROM HORARIO_CLASE
UNION ALL SELECT 'INSCRIPCION', COUNT(*) FROM INSCRIPCION
UNION ALL SELECT 'INSTALACION', COUNT(*) FROM INSTALACION
UNION ALL SELECT 'RESERVA', COUNT(*) FROM RESERVA;

-- ===== B. Transacciones del modelo conceptual =====

-- T1. Clases en las que esta inscrito el miembro 1
PROMPT T1. Clases en las que esta inscrito el miembro 1
SELECT m.nombre, m.apellido, c.nombre AS clase, i.fecha_inscripcion
FROM MIEMBRO m
JOIN INSCRIPCION i ON i.id_miembro = m.id_miembro
JOIN CLASE c ON c.id_clase = i.id_clase
WHERE m.id_miembro = 1
ORDER BY c.nombre;

-- T2. Plazas libres de cada clase
PROMPT T2. Plazas libres de cada clase
SELECT * FROM V_PLAZAS_CLASE ORDER BY id_clase;

-- T3. Clases y alumnos de cada entrenador (incluye entrenadores sin clases)
PROMPT T3. Clases y alumnos de cada entrenador (incluye entrenadores sin clases)
SELECT e.nombre,
       COUNT(DISTINCT c.id_clase) AS clases,
       COUNT(i.id_miembro) AS inscripciones,
       COUNT(DISTINCT i.id_miembro) AS alumnos_distintos
FROM ENTRENADOR e
LEFT JOIN CLASE c ON c.id_entrenador = e.id_entrenador
LEFT JOIN INSCRIPCION i ON i.id_clase = c.id_clase
GROUP BY e.nombre
ORDER BY e.nombre;

-- T4. Reservas de la instalacion 2 el 9 de noviembre de 2026
PROMPT T4. Reservas de la instalacion 2 el 9 de noviembre de 2026
SELECT r.id_reserva, r.hora_inicio, r.duracion_min, r.estado, m.apellido
FROM RESERVA r
JOIN MIEMBRO m ON m.id_miembro = r.id_miembro
WHERE r.id_instalacion = 2 AND r.fecha = DATE '2026-11-09'
ORDER BY r.hora_inicio;

-- T5. Reservas del miembro 1 y su estado
PROMPT T5. Reservas del miembro 1 y su estado
SELECT r.id_reserva, r.fecha, r.hora_inicio, r.estado, ins.nombre AS instalacion
FROM RESERVA r
JOIN INSTALACION ins ON ins.id_instalacion = r.id_instalacion
WHERE r.id_miembro = 1
ORDER BY r.fecha;

-- T6. Reservas que impiden usar la instalacion 2 el 9/11/2026 de 10:30 a 11:30 (minutos 630 a 690)
PROMPT T6. Reservas que impiden usar la instalacion 2 el 9/11/2026 de 10:30 a 11:30 (minutos 630 a 690)
SELECT id_reserva, hora_inicio, duracion_min
FROM RESERVA
WHERE id_instalacion = 2
  AND fecha = DATE '2026-11-09'
  AND estado <> 'CANCELADA'
  AND TO_NUMBER(SUBSTR(hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(hora_inicio, 4, 2)) < 690
  AND TO_NUMBER(SUBSTR(hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(hora_inicio, 4, 2)) + duracion_min > 630;

-- ===== C. Coherencia: cada consulta debe devolver 0 filas =====

-- C1. Clases por encima de su aforo
PROMPT C1. Clases por encima de su aforo
SELECT * FROM V_PLAZAS_CLASE WHERE plazas_libres < 0;

-- C2. Clases sin ningun horario
PROMPT C2. Clases sin ningun horario
SELECT c.id_clase, c.nombre
FROM CLASE c
WHERE NOT EXISTS (SELECT 1 FROM HORARIO_CLASE h WHERE h.id_clase = c.id_clase);

-- C3. Reservas no canceladas solapadas en una misma instalacion
PROMPT C3. Reservas no canceladas solapadas en una misma instalacion
SELECT r1.id_reserva, r2.id_reserva
FROM RESERVA r1
JOIN RESERVA r2 ON r1.id_instalacion = r2.id_instalacion
               AND r1.fecha = r2.fecha
               AND r1.id_reserva < r2.id_reserva
WHERE r1.estado <> 'CANCELADA' AND r2.estado <> 'CANCELADA'
  AND TO_NUMBER(SUBSTR(r1.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r1.hora_inicio, 4, 2))
      < TO_NUMBER(SUBSTR(r2.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r2.hora_inicio, 4, 2)) + r2.duracion_min
  AND TO_NUMBER(SUBSTR(r2.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r2.hora_inicio, 4, 2))
      < TO_NUMBER(SUBSTR(r1.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r1.hora_inicio, 4, 2)) + r1.duracion_min;

-- C4. Reservas no canceladas solapadas de un mismo miembro
PROMPT C4. Reservas no canceladas solapadas de un mismo miembro
SELECT r1.id_reserva, r2.id_reserva
FROM RESERVA r1
JOIN RESERVA r2 ON r1.id_miembro = r2.id_miembro
               AND r1.fecha = r2.fecha
               AND r1.id_reserva < r2.id_reserva
WHERE r1.estado <> 'CANCELADA' AND r2.estado <> 'CANCELADA'
  AND TO_NUMBER(SUBSTR(r1.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r1.hora_inicio, 4, 2))
      < TO_NUMBER(SUBSTR(r2.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r2.hora_inicio, 4, 2)) + r2.duracion_min
  AND TO_NUMBER(SUBSTR(r2.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r2.hora_inicio, 4, 2))
      < TO_NUMBER(SUBSTR(r1.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r1.hora_inicio, 4, 2)) + r1.duracion_min;

-- ===== D. Informes de salida =====

-- D1. Miembros sin clases (cardinalidad minima 0)
PROMPT D1. Miembros sin clases (cardinalidad minima 0)
SELECT m.id_miembro, m.nombre, m.apellido
FROM MIEMBRO m
WHERE NOT EXISTS (SELECT 1 FROM INSCRIPCION i WHERE i.id_miembro = m.id_miembro);

-- D2. Entrenadores sin clases (cardinalidad minima 0)
PROMPT D2. Entrenadores sin clases (cardinalidad minima 0)
SELECT e.id_entrenador, e.nombre
FROM ENTRENADOR e
WHERE NOT EXISTS (SELECT 1 FROM CLASE c WHERE c.id_entrenador = e.id_entrenador);

-- D3. Clases sin inscritos (cardinalidad minima 0)
PROMPT D3. Clases sin inscritos (cardinalidad minima 0)
SELECT id_clase, nombre FROM V_PLAZAS_CLASE WHERE inscritos = 0;

-- D4. Instalaciones sin reservas (cardinalidad minima 0)
PROMPT D4. Instalaciones sin reservas (cardinalidad minima 0)
SELECT ins.id_instalacion, ins.nombre
FROM INSTALACION ins
WHERE NOT EXISTS (SELECT 1 FROM RESERVA r WHERE r.id_instalacion = ins.id_instalacion);

-- D5. Reservas por estado
PROMPT D5. Reservas por estado
SELECT estado, COUNT(*) AS reservas FROM RESERVA GROUP BY estado ORDER BY estado;

-- D6. Edad de los miembros (atributo derivado, no almacenado)
PROMPT D6. Edad de los miembros (atributo derivado, no almacenado)
SELECT id_miembro, nombre, apellido,
       TRUNC(MONTHS_BETWEEN(SYSDATE, fecha_nacimiento) / 12) AS edad
FROM MIEMBRO
ORDER BY id_miembro;

-- ===== E. Pruebas de restricciones: cada sentencia debe fallar con el error indicado =====

-- E1. ORA-00001: clave primaria repetida
PROMPT E1. ORA-00001: clave primaria repetida
INSERT INTO MIEMBRO VALUES (1, 'Prueba', 'Prueba', DATE '2000-01-01', 'Calle', 'Ciudad', 'Provincia', '14000', 'ANUAL');

-- E2. ORA-00001: miembro inscrito dos veces en la misma clase
PROMPT E2. ORA-00001: miembro inscrito dos veces en la misma clase
INSERT INTO INSCRIPCION VALUES (1, 101, DATE '2026-10-01');

-- E3. ORA-02290: tipo de membresia fuera de dominio
PROMPT E3. ORA-02290: tipo de membresia fuera de dominio
INSERT INTO MIEMBRO VALUES (99, 'Prueba', 'Prueba', DATE '2000-01-01', 'Calle', 'Ciudad', 'Provincia', '14000', 'SEMANAL');

-- E4. ORA-02290: estado de reserva fuera de dominio
PROMPT E4. ORA-02290: estado de reserva fuera de dominio
INSERT INTO RESERVA VALUES (9001, DATE '2026-12-01', '10:00', 60, 'ANULADA', 1, 1);

-- E5. ORA-02290: hora imposible
PROMPT E5. ORA-02290: hora imposible
INSERT INTO RESERVA VALUES (9002, DATE '2026-12-01', '25:00', 60, 'PENDIENTE', 1, 1);

-- E6. ORA-02290: aforo no positivo
PROMPT E6. ORA-02290: aforo no positivo
INSERT INTO CLASE VALUES (999, 'Yoga', 'Prueba', 60, 0, 1);

-- E7. ORA-01400: clase sin entrenador principal
PROMPT E7. ORA-01400: clase sin entrenador principal
INSERT INTO CLASE VALUES (999, 'Yoga', 'Prueba', 60, 5, NULL);

-- E8. ORA-02291: reserva de un miembro inexistente
PROMPT E8. ORA-02291: reserva de un miembro inexistente
INSERT INTO RESERVA VALUES (9003, DATE '2026-12-01', '10:00', 60, 'PENDIENTE', 999, 1);

-- E9. ORA-02292: borrar un entrenador que imparte clases
PROMPT E9. ORA-02292: borrar un entrenador que imparte clases
DELETE FROM ENTRENADOR WHERE id_entrenador = 1;

-- E10. ORA-02292: borrar un miembro con reservas (se conserva el historico)
PROMPT E10. ORA-02292: borrar un miembro con reservas (se conserva el historico)
DELETE FROM MIEMBRO WHERE id_miembro = 12;

-- ===== F. Borrado en cascada: debe funcionar y se deshace al final =====

-- F1. Borrar la clase 103 elimina sus 2 horarios y sus 3 inscripciones
PROMPT F1. Borrar la clase 103 elimina sus 2 horarios y sus 3 inscripciones
DELETE FROM CLASE WHERE id_clase = 103;
SELECT COUNT(*) AS horarios_restantes FROM HORARIO_CLASE WHERE id_clase = 103;
SELECT COUNT(*) AS inscripciones_restantes FROM INSCRIPCION WHERE id_clase = 103;

ROLLBACK;
