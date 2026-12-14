-- Proyecto BDA - Problema 3: Sistema de gestion de un club deportivo
-- Fase II: pruebas de los disparadores (ejecutar despues de club_fase2_disparadores.sql)
-- Termina con ROLLBACK: no deja datos. En cada bloque, A = el disparador se activa y B = no se activa.

-- Formato de la salida: columnas estrechas para poder capturarla entera
SET PAGESIZE 100
SET LINESIZE 120
COLUMN id_reserva FORMAT 9999
COLUMN atributo FORMAT A14
COLUMN valor_anterior FORMAT A14
COLUMN valor_nuevo FORMAT A12
COLUMN usuario FORMAT A10
COLUMN id_miembro FORMAT 9999
COLUMN tipo_membresia FORMAT A14
COLUMN nombre FORMAT A20
COLUMN apellido FORMAT A12
COLUMN estado FORMAT A12
COLUMN id_instalacion FORMAT 9999

-- ===== Datos propios de las pruebas: fechas fijas para que el resultado no dependa del dia =====
PROMPT Datos de las pruebas
INSERT INTO RESERVA VALUES (9100, DATE '2020-01-15', '10:00', 60, 'CONFIRMADA', 1, 1);
INSERT INTO RESERVA VALUES (9101, DATE '2030-06-03', '10:00', 60, 'CONFIRMADA', 1, 2);
INSERT INTO RESERVA VALUES (9102, DATE '2030-06-03', '11:00', 60, 'CONFIRMADA', 4, 2);
INSERT INTO RESERVA VALUES (9103, DATE '2030-06-03', '18:00', 60, 'PENDIENTE', 2, 1);
INSERT INTO RESERVA VALUES (9104, DATE '2030-06-04', '17:00', 60, 'CANCELADA', 5, 5);
INSERT INTO RESERVA VALUES (9105, DATE '2030-06-04', '17:00', 60, 'CONFIRMADA', 6, 5);
INSERT INTO RESERVA VALUES (9106, DATE '2030-06-05', '09:00', 60, 'CONFIRMADA', 7, 1);

-- ===== Disparador 1: auditoria =====

PROMPT 1A. Cambia un atributo: 1 fila de auditoria
UPDATE RESERVA SET estado = 'CONFIRMADA' WHERE id_reserva = 9103;

PROMPT 1A. Cambian dos atributos: 2 filas de auditoria
UPDATE RESERVA SET hora_inicio = '11:30', duracion_min = 45 WHERE id_reserva = 9102;

PROMPT 1B. Se escribe el mismo valor: no se audita
UPDATE RESERVA SET estado = 'CONFIRMADA' WHERE id_reserva = 9101;

PROMPT 1B. Columna no auditada: no se audita
UPDATE RESERVA SET id_miembro = 3 WHERE id_reserva = 9103;

PROMPT Informe de auditoria: debe mostrar 3 filas
SELECT id_reserva, atributo, valor_anterior, valor_nuevo, usuario
FROM AUDITORIA_RESERVA
ORDER BY id_auditoria;

-- ===== Disparador 2: seguridad =====

PROMPT 2A. ORA-20002: modificar una reserva de un dia pasado
UPDATE RESERVA SET estado = 'CANCELADA' WHERE id_reserva = 9100;

PROMPT 2A. ORA-20002: borrar una reserva de un dia pasado
DELETE FROM RESERVA WHERE id_reserva = 9100;

PROMPT 2B. Modificar una reserva futura funciona
UPDATE RESERVA SET duracion_min = 30 WHERE id_reserva = 9103;

PROMPT 2B. Borrar una reserva futura funciona
DELETE FROM RESERVA WHERE id_reserva = 9106;

-- ===== Disparador 3: dominio de tipo_membresia =====

PROMPT 3A. ORA-20003: valor fuera de dominio al insertar
INSERT INTO MIEMBRO VALUES (9901, 'Prueba', 'Prueba', DATE '2000-01-01', 'Calle', 'Ciudad', 'Provincia', '14000', 'SEMANAL');

PROMPT 3A. ORA-20003: valor fuera de dominio al modificar
UPDATE MIEMBRO SET tipo_membresia = 'DIARIO' WHERE id_miembro = 1;

PROMPT 3B. Valor valido en minusculas: se acepta y se guarda en mayusculas
INSERT INTO MIEMBRO VALUES (9902, 'Prueba', 'Prueba', DATE '2000-01-01', 'Calle', 'Ciudad', 'Provincia', '14000', 'mensual');
SELECT id_miembro, tipo_membresia FROM MIEMBRO WHERE id_miembro = 9902;

PROMPT 3B. Columna no vigilada: funciona
UPDATE MIEMBRO SET nombre = 'Ana Maria' WHERE id_miembro = 1;

-- ===== Disparador 4: integridad referencial RESERVA - INSTALACION =====

PROMPT 4A. ORA-20004: reserva de una instalacion inexistente
INSERT INTO RESERVA VALUES (9201, DATE '2030-06-06', '10:00', 60, 'PENDIENTE', 1, 999);

PROMPT 4A. ORA-20004: cambiar a una instalacion inexistente
UPDATE RESERVA SET id_instalacion = 999 WHERE id_reserva = 9101;

PROMPT 4A. ORA-20005: borrar una instalacion con reservas
DELETE FROM INSTALACION WHERE id_instalacion = 2;

PROMPT 4A. ORA-20005: cambiar el identificador de una instalacion con reservas
UPDATE INSTALACION SET id_instalacion = 77 WHERE id_instalacion = 2;

PROMPT 4B. Reserva de una instalacion existente: funciona
INSERT INTO RESERVA VALUES (9202, DATE '2030-06-06', '10:00', 60, 'PENDIENTE', 1, 4);

PROMPT 4B. Borrar una instalacion sin reservas: funciona
DELETE FROM INSTALACION WHERE id_instalacion = 6;

PROMPT 4B. Cambiar el nombre de una instalacion con reservas: funciona
UPDATE INSTALACION SET nombre = 'Cancha central' WHERE id_instalacion = 2;

-- ===== Disparador 5: aforo =====

PROMPT 5A. ORA-20006: inscribirse en la clase 103, que esta llena
INSERT INTO INSCRIPCION VALUES (1, 103, DATE '2026-10-01');

PROMPT 5A. ORA-20007: bajar el aforo de la clase 103 por debajo de sus 3 inscritos
UPDATE CLASE SET max_asistentes = 2 WHERE id_clase = 103;

PROMPT 5B. Inscribirse en una clase con plazas: funciona
INSERT INTO INSCRIPCION VALUES (1, 108, DATE '2026-10-01');

PROMPT 5B. Subir el aforo: funciona
UPDATE CLASE SET max_asistentes = 4 WHERE id_clase = 103;

PROMPT 5B. Con el aforo ampliado ya cabe un inscrito mas en la clase 103
INSERT INTO INSCRIPCION VALUES (1, 103, DATE '2026-10-01');

-- ===== Disparador adicional: solapes =====

PROMPT 6A. ORA-20008: la instalacion 2 esta ocupada de 10:00 a 11:00
INSERT INTO RESERVA VALUES (9301, DATE '2030-06-03', '10:30', 60, 'PENDIENTE', 5, 2);

PROMPT 6A. ORA-20008: reactivar una reserva cancelada cuyo hueco ya esta ocupado
UPDATE RESERVA SET estado = 'PENDIENTE' WHERE id_reserva = 9104;

PROMPT 6A. ORA-20009: el miembro 1 ya tiene una reserva a esa hora en otra instalacion
INSERT INTO RESERVA VALUES (9302, DATE '2030-06-03', '10:30', 60, 'PENDIENTE', 1, 4);

PROMPT 6B. Reserva contigua de 11:00 a 11:30: funciona
INSERT INTO RESERVA VALUES (9303, DATE '2030-06-03', '11:00', 30, 'PENDIENTE', 8, 2);

PROMPT 6B. Reserva cancelada en un hueco ocupado: funciona
INSERT INTO RESERVA VALUES (9304, DATE '2030-06-03', '10:00', 60, 'CANCELADA', 7, 2);

-- ===== Comprobacion final =====

ROLLBACK;

PROMPT Tras el ROLLBACK la auditoria queda vacia y RESERVA vuelve a sus 15 filas
SELECT COUNT(*) AS filas_auditoria FROM AUDITORIA_RESERVA;
SELECT COUNT(*) AS filas_reserva FROM RESERVA;
