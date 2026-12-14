-- Proyecto BDA - Problema 3: Sistema de gestion de un club deportivo
-- Fase II: disparadores (ejecutar despues de club_fase1_creacion.sql)

-- Limpieza (ignora los errores ORA-00942, ORA-02289 y ORA-02443 en la primera ejecucion o al repetirla)
DROP TABLE AUDITORIA_RESERVA CASCADE CONSTRAINTS;
DROP SEQUENCE SEQ_AUDITORIA_RESERVA;

-- ===== Disparador 1: auditoria de las modificaciones de RESERVA =====

CREATE SEQUENCE SEQ_AUDITORIA_RESERVA;

CREATE TABLE AUDITORIA_RESERVA (
    id_auditoria NUMBER(10) PRIMARY KEY,
    id_reserva NUMBER(8) NOT NULL,
    atributo VARCHAR2(30) NOT NULL,
    valor_anterior VARCHAR2(30),
    valor_nuevo VARCHAR2(30),
    usuario VARCHAR2(30) NOT NULL,
    fecha_cambio DATE NOT NULL
);

CREATE OR REPLACE TRIGGER TRG_AUD_RESERVA
AFTER UPDATE OF fecha, hora_inicio, duracion_min, estado ON RESERVA
FOR EACH ROW
WHEN (OLD.fecha <> NEW.fecha OR OLD.hora_inicio <> NEW.hora_inicio
      OR OLD.duracion_min <> NEW.duracion_min OR OLD.estado <> NEW.estado)
DECLARE
    PROCEDURE registrar(p_reserva NUMBER, p_atributo VARCHAR2, p_anterior VARCHAR2, p_nuevo VARCHAR2) IS
    BEGIN
        IF p_anterior <> p_nuevo THEN
            INSERT INTO AUDITORIA_RESERVA
            VALUES (SEQ_AUDITORIA_RESERVA.NEXTVAL, p_reserva, p_atributo,
                    p_anterior, p_nuevo, USER, SYSDATE);
        END IF;
    END;
BEGIN
    registrar(:OLD.id_reserva, 'FECHA', TO_CHAR(:OLD.fecha, 'YYYY-MM-DD'), TO_CHAR(:NEW.fecha, 'YYYY-MM-DD'));
    registrar(:OLD.id_reserva, 'HORA_INICIO', :OLD.hora_inicio, :NEW.hora_inicio);
    registrar(:OLD.id_reserva, 'DURACION_MIN', TO_CHAR(:OLD.duracion_min), TO_CHAR(:NEW.duracion_min));
    registrar(:OLD.id_reserva, 'ESTADO', :OLD.estado, :NEW.estado);
END;
/

-- ===== Disparador 2: seguridad, las reservas de dias pasados no se modifican ni se borran =====

CREATE OR REPLACE TRIGGER TRG_SEG_RESERVA
BEFORE UPDATE OR DELETE ON RESERVA
FOR EACH ROW
BEGIN
    IF :OLD.fecha < TRUNC(SYSDATE) THEN
        RAISE_APPLICATION_ERROR(-20002, 'Una reserva de un dia pasado no se puede modificar ni borrar');
    END IF;
END;
/

-- ===== Disparador 3: sustituye a la restriccion de dominio ck_miembro_membresia =====

ALTER TABLE MIEMBRO DROP CONSTRAINT ck_miembro_membresia;

CREATE OR REPLACE TRIGGER TRG_DOM_MEMBRESIA
BEFORE INSERT OR UPDATE OF tipo_membresia ON MIEMBRO
FOR EACH ROW
BEGIN
    :NEW.tipo_membresia := UPPER(TRIM(:NEW.tipo_membresia));
    IF :NEW.tipo_membresia IS NULL OR :NEW.tipo_membresia NOT IN ('MENSUAL', 'ANUAL') THEN
        RAISE_APPLICATION_ERROR(-20003, 'El tipo de membresia debe ser MENSUAL o ANUAL');
    END IF;
END;
/

-- ===== Disparador 4: sustituye a la clave externa fk_reserva_instalacion =====

ALTER TABLE RESERVA DROP CONSTRAINT fk_reserva_instalacion;

-- Lado hijo: la instalacion de una reserva debe existir
CREATE OR REPLACE TRIGGER TRG_FK_RESERVA_INSTALACION
BEFORE INSERT OR UPDATE OF id_instalacion ON RESERVA
FOR EACH ROW
DECLARE
    v_existe NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_existe
    FROM INSTALACION
    WHERE id_instalacion = :NEW.id_instalacion;

    IF v_existe = 0 THEN
        RAISE_APPLICATION_ERROR(-20004, 'La instalacion de la reserva no existe');
    END IF;
END;
/

-- Lado padre: una instalacion con reservas no se borra ni cambia de identificador
CREATE OR REPLACE TRIGGER TRG_FK_INSTALACION_RESERVA
BEFORE DELETE OR UPDATE OF id_instalacion ON INSTALACION
FOR EACH ROW
DECLARE
    v_reservas NUMBER;
BEGIN
    IF DELETING OR :OLD.id_instalacion <> :NEW.id_instalacion THEN
        SELECT COUNT(*) INTO v_reservas
        FROM RESERVA
        WHERE id_instalacion = :OLD.id_instalacion;

        IF v_reservas > 0 THEN
            RAISE_APPLICATION_ERROR(-20005, 'La instalacion tiene reservas asociadas');
        END IF;
    END IF;
END;
/

-- ===== Disparador 5: el aforo depende de la extension de otra tabla =====

-- Una inscripcion no puede superar el aforo fijado en CLASE (a nivel de sentencia, sin tabla mutante)
CREATE OR REPLACE TRIGGER TRG_AFORO_INSCRIPCION
AFTER INSERT OR UPDATE OF id_clase ON INSCRIPCION
DECLARE
    v_excedidas NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_excedidas FROM V_PLAZAS_CLASE WHERE plazas_libres < 0;

    IF v_excedidas > 0 THEN
        RAISE_APPLICATION_ERROR(-20006, 'La clase ha alcanzado su numero maximo de asistentes');
    END IF;
END;
/

-- El aforo de una clase no puede bajar por debajo de sus inscritos en INSCRIPCION
CREATE OR REPLACE TRIGGER TRG_AFORO_CLASE
AFTER UPDATE OF max_asistentes ON CLASE
DECLARE
    v_excedidas NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_excedidas FROM V_PLAZAS_CLASE WHERE plazas_libres < 0;

    IF v_excedidas > 0 THEN
        RAISE_APPLICATION_ERROR(-20007, 'El aforo no puede ser menor que el numero de inscritos');
    END IF;
END;
/

-- ===== Disparador adicional: reglas de solape anunciadas en el modelo conceptual =====

CREATE OR REPLACE TRIGGER TRG_SOLAPE_RESERVA
AFTER INSERT OR UPDATE OF fecha, hora_inicio, duracion_min, estado, id_miembro, id_instalacion ON RESERVA
DECLARE
    v_solapes NUMBER;
BEGIN
    SELECT COUNT(*) INTO v_solapes
    FROM RESERVA r1
    JOIN RESERVA r2 ON r1.id_instalacion = r2.id_instalacion
                   AND r1.fecha = r2.fecha
                   AND r1.id_reserva < r2.id_reserva
    WHERE r1.estado <> 'CANCELADA' AND r2.estado <> 'CANCELADA'
      AND TO_NUMBER(SUBSTR(r1.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r1.hora_inicio, 4, 2))
          < TO_NUMBER(SUBSTR(r2.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r2.hora_inicio, 4, 2)) + r2.duracion_min
      AND TO_NUMBER(SUBSTR(r2.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r2.hora_inicio, 4, 2))
          < TO_NUMBER(SUBSTR(r1.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r1.hora_inicio, 4, 2)) + r1.duracion_min;

    IF v_solapes > 0 THEN
        RAISE_APPLICATION_ERROR(-20008, 'La instalacion ya esta reservada en ese horario');
    END IF;

    SELECT COUNT(*) INTO v_solapes
    FROM RESERVA r1
    JOIN RESERVA r2 ON r1.id_miembro = r2.id_miembro
                   AND r1.fecha = r2.fecha
                   AND r1.id_reserva < r2.id_reserva
    WHERE r1.estado <> 'CANCELADA' AND r2.estado <> 'CANCELADA'
      AND TO_NUMBER(SUBSTR(r1.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r1.hora_inicio, 4, 2))
          < TO_NUMBER(SUBSTR(r2.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r2.hora_inicio, 4, 2)) + r2.duracion_min
      AND TO_NUMBER(SUBSTR(r2.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r2.hora_inicio, 4, 2))
          < TO_NUMBER(SUBSTR(r1.hora_inicio, 1, 2)) * 60 + TO_NUMBER(SUBSTR(r1.hora_inicio, 4, 2)) + r1.duracion_min;

    IF v_solapes > 0 THEN
        RAISE_APPLICATION_ERROR(-20009, 'El miembro ya tiene otra reserva en ese horario');
    END IF;
END;
/

-- Comprobacion: los ocho disparadores deben aparecer como VALID y ENABLED
SET LINESIZE 120
COLUMN trigger_name FORMAT A28
COLUMN table_name FORMAT A14
SELECT t.trigger_name, t.table_name, o.status AS compilacion, t.status AS estado
FROM user_triggers t
JOIN user_objects o ON o.object_name = t.trigger_name AND o.object_type = 'TRIGGER'
WHERE t.trigger_name IN ('TRG_AUD_RESERVA', 'TRG_SEG_RESERVA', 'TRG_DOM_MEMBRESIA',
                         'TRG_FK_RESERVA_INSTALACION', 'TRG_FK_INSTALACION_RESERVA',
                         'TRG_AFORO_INSCRIPCION', 'TRG_AFORO_CLASE', 'TRG_SOLAPE_RESERVA')
ORDER BY t.trigger_name;
