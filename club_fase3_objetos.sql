-- Proyecto BDA - Problema 3: Sistema de gestion de un club deportivo
-- Fase III: base de datos objeto-relacional (Oracle)
-- Requiere las tablas de la Fase I (MIEMBRO, ENTRENADOR, CLASE, HORARIO_CLASE, INSCRIPCION, INSTALACION, RESERVA)
-- con su carga: los datos se migran desde ellas a las nuevas tablas de objetos.

SET ECHO ON
SET DEFINE OFF

-- Limpieza (ignora los errores ORA-00942 / ORA-04043 si algo aun no existe)
DROP TABLE RESERVA_TAB CASCADE CONSTRAINTS;
DROP TABLE CLASE_TAB CASCADE CONSTRAINTS;
DROP TABLE INSTALACION_TAB CASCADE CONSTRAINTS;
DROP TABLE ENTRENADOR_TAB CASCADE CONSTRAINTS;
DROP TABLE MIEMBRO_TAB CASCADE CONSTRAINTS;
DROP TYPE RESERVA_T FORCE;
DROP TYPE CLASE_T FORCE;
DROP TYPE INSCRIPCIONES_T FORCE;
DROP TYPE INSCRIPCION_T FORCE;
DROP TYPE HORARIOS_T FORCE;
DROP TYPE HORARIO_T FORCE;
DROP TYPE INSTALACION_T FORCE;
DROP TYPE ENTRENADOR_T FORCE;
DROP TYPE MIEMBRO_T FORCE;
DROP TYPE TELEFONOS_T FORCE;
DROP TYPE DIRECCION_T FORCE;

-- 1. Tipos de objeto y de coleccion

CREATE TYPE DIRECCION_T AS OBJECT (
    calle VARCHAR2(100),
    ciudad VARCHAR2(50),
    provincia VARCHAR2(50),
    codigo_postal VARCHAR2(10)
);
/

-- Atributo de tipo array (VARRAY): como maximo 3 telefonos por miembro
CREATE TYPE TELEFONOS_T AS VARRAY(3) OF VARCHAR2(15);
/

CREATE TYPE MIEMBRO_T AS OBJECT (
    id_miembro NUMBER(6),
    nombre VARCHAR2(50),
    apellido VARCHAR2(80),
    fecha_nacimiento DATE,
    direccion DIRECCION_T,
    tipo_membresia VARCHAR2(7),
    telefonos TELEFONOS_T
);
/

CREATE TYPE ENTRENADOR_T AS OBJECT (
    id_entrenador NUMBER(6),
    nombre VARCHAR2(100),
    especializacion VARCHAR2(50),
    anios_experiencia NUMBER(2),
    MEMBER FUNCTION categoria RETURN VARCHAR2
);
/

CREATE TYPE BODY ENTRENADOR_T AS
    MEMBER FUNCTION categoria RETURN VARCHAR2 IS
    BEGIN
        IF SELF.anios_experiencia < 3 THEN
            RETURN 'JUNIOR';
        ELSIF SELF.anios_experiencia < 10 THEN
            RETURN 'SENIOR';
        ELSE
            RETURN 'EXPERTO';
        END IF;
    END;
END;
/

CREATE TYPE INSTALACION_T AS OBJECT (
    id_instalacion NUMBER(6),
    nombre VARCHAR2(100),
    tipo VARCHAR2(50),
    capacidad NUMBER(4)
);
/

-- Horarios de una clase: tabla anidada
CREATE TYPE HORARIO_T AS OBJECT (
    dia_semana VARCHAR2(3),
    hora_inicio VARCHAR2(5)
);
/

CREATE TYPE HORARIOS_T AS TABLE OF HORARIO_T;
/

-- Inscripciones de una clase: tabla anidada con una referencia al miembro
CREATE TYPE INSCRIPCION_T AS OBJECT (
    miembro REF MIEMBRO_T,
    fecha_inscripcion DATE
);
/

CREATE TYPE INSCRIPCIONES_T AS TABLE OF INSCRIPCION_T;
/

CREATE TYPE CLASE_T AS OBJECT (
    id_clase NUMBER(6),
    tipo VARCHAR2(50),
    nombre VARCHAR2(100),
    duracion_min NUMBER(3),
    max_asistentes NUMBER(3),
    entrenador REF ENTRENADOR_T,
    horarios HORARIOS_T,
    inscripciones INSCRIPCIONES_T,
    MEMBER FUNCTION inscritos RETURN NUMBER,
    MEMBER FUNCTION plazas_libres RETURN NUMBER
);
/

CREATE TYPE BODY CLASE_T AS
    MEMBER FUNCTION inscritos RETURN NUMBER IS
    BEGIN
        RETURN NVL(SELF.inscripciones.COUNT, 0);
    END;
    MEMBER FUNCTION plazas_libres RETURN NUMBER IS
    BEGIN
        RETURN SELF.max_asistentes - NVL(SELF.inscripciones.COUNT, 0);
    END;
END;
/

CREATE TYPE RESERVA_T AS OBJECT (
    id_reserva NUMBER(8),
    fecha DATE,
    hora_inicio VARCHAR2(5),
    duracion_min NUMBER(3),
    estado VARCHAR2(10),
    miembro REF MIEMBRO_T,
    instalacion REF INSTALACION_T,
    MEMBER FUNCTION hora_fin RETURN VARCHAR2
);
/

CREATE TYPE BODY RESERVA_T AS
    MEMBER FUNCTION hora_fin RETURN VARCHAR2 IS
    BEGIN
        RETURN TO_CHAR(TO_DATE(SELF.hora_inicio, 'HH24:MI') + SELF.duracion_min / 1440, 'HH24:MI');
    END;
END;
/

-- 2. Tablas de objetos

CREATE TABLE MIEMBRO_TAB OF MIEMBRO_T (
    id_miembro PRIMARY KEY,
    nombre NOT NULL,
    apellido NOT NULL,
    fecha_nacimiento NOT NULL,
    direccion NOT NULL,
    tipo_membresia NOT NULL,
    CONSTRAINT ck_miembro_tab_membresia CHECK (tipo_membresia IN ('MENSUAL', 'ANUAL'))
);

CREATE TABLE ENTRENADOR_TAB OF ENTRENADOR_T (
    id_entrenador PRIMARY KEY,
    nombre NOT NULL,
    especializacion NOT NULL,
    anios_experiencia NOT NULL,
    CONSTRAINT ck_entrenador_tab_exp CHECK (anios_experiencia >= 0)
);

CREATE TABLE INSTALACION_TAB OF INSTALACION_T (
    id_instalacion PRIMARY KEY,
    nombre NOT NULL,
    tipo NOT NULL,
    capacidad NOT NULL,
    CONSTRAINT ck_instalacion_tab_cap CHECK (capacidad > 0)
);

CREATE TABLE CLASE_TAB OF CLASE_T (
    id_clase PRIMARY KEY,
    tipo NOT NULL,
    nombre NOT NULL,
    duracion_min NOT NULL,
    max_asistentes NOT NULL,
    entrenador NOT NULL,
    CONSTRAINT ck_clase_tab_duracion CHECK (duracion_min > 0),
    CONSTRAINT ck_clase_tab_aforo CHECK (max_asistentes > 0),
    SCOPE FOR (entrenador) IS ENTRENADOR_TAB
)
NESTED TABLE horarios STORE AS HORARIOS_NT
NESTED TABLE inscripciones STORE AS INSCRIPCIONES_NT;

ALTER TABLE INSCRIPCIONES_NT ADD (SCOPE FOR (miembro) IS MIEMBRO_TAB);

CREATE TABLE RESERVA_TAB OF RESERVA_T (
    id_reserva PRIMARY KEY,
    fecha NOT NULL,
    hora_inicio NOT NULL,
    duracion_min NOT NULL,
    estado DEFAULT 'PENDIENTE' NOT NULL,
    miembro NOT NULL,
    instalacion NOT NULL,
    CONSTRAINT ck_reserva_tab_hora CHECK (REGEXP_LIKE(hora_inicio, '^([01][0-9]|2[0-3]):[0-5][0-9]$')),
    CONSTRAINT ck_reserva_tab_duracion CHECK (duracion_min > 0),
    CONSTRAINT ck_reserva_tab_estado CHECK (estado IN ('CONFIRMADA', 'PENDIENTE', 'CANCELADA')),
    SCOPE FOR (miembro) IS MIEMBRO_TAB,
    SCOPE FOR (instalacion) IS INSTALACION_TAB
);

-- 3. Migracion de los datos desde las tablas relacionales de la Fase I

INSERT INTO MIEMBRO_TAB
SELECT MIEMBRO_T(m.id_miembro, m.nombre, m.apellido, m.fecha_nacimiento,
                 DIRECCION_T(m.calle, m.ciudad, m.provincia, m.codigo_postal),
                 m.tipo_membresia, TELEFONOS_T())
FROM MIEMBRO m;

INSERT INTO ENTRENADOR_TAB
SELECT ENTRENADOR_T(e.id_entrenador, e.nombre, e.especializacion, e.anios_experiencia)
FROM ENTRENADOR e;

INSERT INTO INSTALACION_TAB
SELECT INSTALACION_T(i.id_instalacion, i.nombre, i.tipo, i.capacidad)
FROM INSTALACION i;

INSERT INTO CLASE_TAB
SELECT CLASE_T(c.id_clase, c.tipo, c.nombre, c.duracion_min, c.max_asistentes,
               (SELECT REF(e) FROM ENTRENADOR_TAB e WHERE e.id_entrenador = c.id_entrenador),
               CAST(MULTISET(SELECT HORARIO_T(h.dia_semana, h.hora_inicio)
                             FROM HORARIO_CLASE h
                             WHERE h.id_clase = c.id_clase) AS HORARIOS_T),
               CAST(MULTISET(SELECT INSCRIPCION_T(REF(mt), i.fecha_inscripcion)
                             FROM INSCRIPCION i
                             JOIN MIEMBRO_TAB mt ON mt.id_miembro = i.id_miembro
                             WHERE i.id_clase = c.id_clase) AS INSCRIPCIONES_T))
FROM CLASE c;

INSERT INTO RESERVA_TAB
SELECT RESERVA_T(r.id_reserva, r.fecha, r.hora_inicio, r.duracion_min, r.estado,
                 (SELECT REF(mt) FROM MIEMBRO_TAB mt WHERE mt.id_miembro = r.id_miembro),
                 (SELECT REF(it) FROM INSTALACION_TAB it WHERE it.id_instalacion = r.id_instalacion))
FROM RESERVA r;

-- 4. Telefonos de contacto (atributo nuevo, solo existe en el esquema objeto-relacional)
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('600111222', '957111222') WHERE id_miembro = 1;
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('611222333') WHERE id_miembro = 2;
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('622333444', '957222333', '957333444') WHERE id_miembro = 3;
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('633444555') WHERE id_miembro = 4;
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('644555666', '957444555') WHERE id_miembro = 5;
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('655666777') WHERE id_miembro = 6;
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('666777888') WHERE id_miembro = 7;
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('677888999', '957555666') WHERE id_miembro = 8;
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('688999000') WHERE id_miembro = 9;
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('699000111') WHERE id_miembro = 10;
UPDATE MIEMBRO_TAB SET telefonos = TELEFONOS_T('610111222') WHERE id_miembro = 11;

COMMIT;
