-- Proyecto BDA - Problema 3: Sistema de gestion de un club deportivo
-- Fase I: creacion de tablas y carga de datos (Oracle)

-- Limpieza de la base de datos (ignora el error ORA-00942 si alguna tabla aun no existe)
DROP VIEW V_PLAZAS_CLASE;
DROP TABLE RESERVA CASCADE CONSTRAINTS;
DROP TABLE INSCRIPCION CASCADE CONSTRAINTS;
DROP TABLE HORARIO_CLASE CASCADE CONSTRAINTS;
DROP TABLE CLASE CASCADE CONSTRAINTS;
DROP TABLE INSTALACION CASCADE CONSTRAINTS;
DROP TABLE ENTRENADOR CASCADE CONSTRAINTS;
DROP TABLE MIEMBRO CASCADE CONSTRAINTS;

-- Creacion de la tabla MIEMBRO
CREATE TABLE MIEMBRO (
    id_miembro NUMBER(6) PRIMARY KEY,
    nombre VARCHAR2(50) NOT NULL,
    apellido VARCHAR2(80) NOT NULL,
    fecha_nacimiento DATE NOT NULL,
    calle VARCHAR2(100) NOT NULL,
    ciudad VARCHAR2(50) NOT NULL,
    provincia VARCHAR2(50) NOT NULL,
    codigo_postal VARCHAR2(10) NOT NULL,
    tipo_membresia VARCHAR2(7) NOT NULL,
    CONSTRAINT ck_miembro_membresia CHECK (tipo_membresia IN ('MENSUAL', 'ANUAL'))
);

-- Creacion de la tabla ENTRENADOR
CREATE TABLE ENTRENADOR (
    id_entrenador NUMBER(6) PRIMARY KEY,
    nombre VARCHAR2(100) NOT NULL,
    especializacion VARCHAR2(50) NOT NULL,
    anios_experiencia NUMBER(2) NOT NULL,
    CONSTRAINT ck_entrenador_experiencia CHECK (anios_experiencia >= 0)
);

-- Creacion de la tabla CLASE (Relacionada 1,N con ENTRENADOR)
CREATE TABLE CLASE (
    id_clase NUMBER(6) PRIMARY KEY,
    tipo VARCHAR2(50) NOT NULL,
    nombre VARCHAR2(100) NOT NULL,
    duracion_min NUMBER(3) NOT NULL,
    max_asistentes NUMBER(3) NOT NULL,
    id_entrenador NUMBER(6) NOT NULL,
    CONSTRAINT ck_clase_duracion CHECK (duracion_min > 0),
    CONSTRAINT ck_clase_aforo CHECK (max_asistentes > 0),
    CONSTRAINT fk_clase_entrenador FOREIGN KEY (id_entrenador) REFERENCES ENTRENADOR(id_entrenador)
);

-- Creacion de la tabla HORARIO_CLASE (atributo multivaluado de CLASE)
CREATE TABLE HORARIO_CLASE (
    id_clase NUMBER(6),
    dia_semana VARCHAR2(3),
    hora_inicio VARCHAR2(5),
    PRIMARY KEY (id_clase, dia_semana, hora_inicio),
    CONSTRAINT ck_horario_dia CHECK (dia_semana IN ('LUN', 'MAR', 'MIE', 'JUE', 'VIE', 'SAB', 'DOM')),
    CONSTRAINT ck_horario_hora CHECK (REGEXP_LIKE(hora_inicio, '^([01][0-9]|2[0-3]):[0-5][0-9]$')),
    CONSTRAINT fk_horario_clase FOREIGN KEY (id_clase) REFERENCES CLASE(id_clase) ON DELETE CASCADE
);

-- Creacion de la tabla INSCRIPCION (Relacion N,N entre MIEMBRO y CLASE)
CREATE TABLE INSCRIPCION (
    id_miembro NUMBER(6),
    id_clase NUMBER(6),
    fecha_inscripcion DATE DEFAULT SYSDATE NOT NULL,
    PRIMARY KEY (id_miembro, id_clase),
    CONSTRAINT fk_inscripcion_miembro FOREIGN KEY (id_miembro) REFERENCES MIEMBRO(id_miembro) ON DELETE CASCADE,
    CONSTRAINT fk_inscripcion_clase FOREIGN KEY (id_clase) REFERENCES CLASE(id_clase) ON DELETE CASCADE
);

-- Creacion de la tabla INSTALACION
CREATE TABLE INSTALACION (
    id_instalacion NUMBER(6) PRIMARY KEY,
    nombre VARCHAR2(100) NOT NULL,
    tipo VARCHAR2(50) NOT NULL,
    capacidad NUMBER(4) NOT NULL,
    CONSTRAINT ck_instalacion_capacidad CHECK (capacidad > 0)
);

-- Creacion de la tabla RESERVA (Relacionada 1,N con MIEMBRO e INSTALACION)
CREATE TABLE RESERVA (
    id_reserva NUMBER(8) PRIMARY KEY,
    fecha DATE NOT NULL,
    hora_inicio VARCHAR2(5) NOT NULL,
    duracion_min NUMBER(3) NOT NULL,
    estado VARCHAR2(10) DEFAULT 'PENDIENTE' NOT NULL,
    id_miembro NUMBER(6) NOT NULL,
    id_instalacion NUMBER(6) NOT NULL,
    CONSTRAINT ck_reserva_hora CHECK (REGEXP_LIKE(hora_inicio, '^([01][0-9]|2[0-3]):[0-5][0-9]$')),
    CONSTRAINT ck_reserva_duracion CHECK (duracion_min > 0),
    CONSTRAINT ck_reserva_estado CHECK (estado IN ('CONFIRMADA', 'PENDIENTE', 'CANCELADA')),
    CONSTRAINT fk_reserva_miembro FOREIGN KEY (id_miembro) REFERENCES MIEMBRO(id_miembro),
    CONSTRAINT fk_reserva_instalacion FOREIGN KEY (id_instalacion) REFERENCES INSTALACION(id_instalacion)
);

-- Indice para consultar las reservas de una instalacion por fecha (T4 y T6)
CREATE INDEX ix_reserva_instalacion_fecha ON RESERVA(id_instalacion, fecha);

-- Vista de usuario con las plazas libres de cada clase (T2)
CREATE OR REPLACE VIEW V_PLAZAS_CLASE AS
SELECT c.id_clase, c.nombre, c.max_asistentes,
       COUNT(i.id_miembro) AS inscritos,
       c.max_asistentes - COUNT(i.id_miembro) AS plazas_libres
FROM CLASE c
LEFT JOIN INSCRIPCION i ON i.id_clase = c.id_clase
GROUP BY c.id_clase, c.nombre, c.max_asistentes;

-- Carga de MIEMBRO
INSERT INTO MIEMBRO VALUES (1, 'Ana', 'Lopez', DATE '1990-03-14', 'Calle Gondomar 5', 'Cordoba', 'Cordoba', '14003', 'ANUAL');
INSERT INTO MIEMBRO VALUES (2, 'Luis', 'Garcia', DATE '1985-07-22', 'Avenida de America 12', 'Cordoba', 'Cordoba', '14008', 'MENSUAL');
INSERT INTO MIEMBRO VALUES (3, 'Carmen', 'Ruiz', DATE '1978-11-02', 'Calle Cruz Conde 20', 'Cordoba', 'Cordoba', '14001', 'ANUAL');
INSERT INTO MIEMBRO VALUES (4, 'Miguel', 'Torres', DATE '1995-01-30', 'Calle Alfaros 9', 'Cordoba', 'Cordoba', '14001', 'MENSUAL');
INSERT INTO MIEMBRO VALUES (5, 'Sofia', 'Navarro', DATE '2000-06-18', 'Avenida del Brillante 88', 'Cordoba', 'Cordoba', '14012', 'ANUAL');
INSERT INTO MIEMBRO VALUES (6, 'David', 'Romero', DATE '1992-09-05', 'Calle San Pablo 3', 'Cordoba', 'Cordoba', '14002', 'MENSUAL');
INSERT INTO MIEMBRO VALUES (7, 'Lucia', 'Molina', DATE '1988-12-11', 'Avenida de Barcelona 40', 'Cordoba', 'Cordoba', '14010', 'ANUAL');
INSERT INTO MIEMBRO VALUES (8, 'Antonio', 'Castro', DATE '1969-04-25', 'Calle Claudio Marcelo 7', 'Cordoba', 'Cordoba', '14002', 'ANUAL');
INSERT INTO MIEMBRO VALUES (9, 'Paula', 'Serrano', DATE '1998-02-14', 'Calle Maestro Priego Lopez 15', 'Cordoba', 'Cordoba', '14004', 'MENSUAL');
INSERT INTO MIEMBRO VALUES (10, 'Jorge', 'Iglesias', DATE '1975-08-08', 'Calle Corredera 2', 'Montilla', 'Cordoba', '14550', 'ANUAL');
INSERT INTO MIEMBRO VALUES (11, 'Isabel', 'Prieto', DATE '1982-05-19', 'Calle Feria 10', 'Lucena', 'Cordoba', '14900', 'MENSUAL');
INSERT INTO MIEMBRO VALUES (12, 'Hugo', 'Marin', DATE '2003-10-27', 'Avenida de la Victoria 6', 'Cordoba', 'Cordoba', '14004', 'MENSUAL');

-- Carga de ENTRENADOR
INSERT INTO ENTRENADOR VALUES (1, 'Laura Medina', 'Yoga', 8);
INSERT INTO ENTRENADOR VALUES (2, 'Carlos Ruiz', 'Natacion', 12);
INSERT INTO ENTRENADOR VALUES (3, 'Marta Ortega', 'Spinning', 5);
INSERT INTO ENTRENADOR VALUES (4, 'Javier Soto', 'Tenis', 15);
INSERT INTO ENTRENADOR VALUES (5, 'Elena Vargas', 'Pilates', 3);
INSERT INTO ENTRENADOR VALUES (6, 'Pablo Rey', 'Musculacion', 1);

-- Carga de CLASE
INSERT INTO CLASE VALUES (101, 'Yoga', 'Yoga iniciacion', 60, 5, 1);
INSERT INTO CLASE VALUES (102, 'Yoga', 'Yoga avanzado', 75, 4, 1);
INSERT INTO CLASE VALUES (103, 'Spinning', 'Spinning intensivo', 45, 3, 3);
INSERT INTO CLASE VALUES (104, 'Natacion', 'Natacion adultos', 60, 6, 2);
INSERT INTO CLASE VALUES (105, 'Natacion', 'Aquagym', 45, 5, 2);
INSERT INTO CLASE VALUES (106, 'Tenis', 'Tenis iniciacion', 90, 4, 4);
INSERT INTO CLASE VALUES (107, 'Pilates', 'Pilates suelo', 50, 4, 5);
INSERT INTO CLASE VALUES (108, 'Spinning', 'Spinning suave', 45, 6, 3);

-- Carga de HORARIO_CLASE
INSERT INTO HORARIO_CLASE VALUES (101, 'LUN', '10:00');
INSERT INTO HORARIO_CLASE VALUES (101, 'MIE', '10:00');
INSERT INTO HORARIO_CLASE VALUES (102, 'MAR', '19:00');
INSERT INTO HORARIO_CLASE VALUES (102, 'JUE', '19:00');
INSERT INTO HORARIO_CLASE VALUES (103, 'LUN', '20:00');
INSERT INTO HORARIO_CLASE VALUES (103, 'VIE', '20:00');
INSERT INTO HORARIO_CLASE VALUES (104, 'MAR', '09:00');
INSERT INTO HORARIO_CLASE VALUES (104, 'JUE', '09:00');
INSERT INTO HORARIO_CLASE VALUES (105, 'SAB', '11:00');
INSERT INTO HORARIO_CLASE VALUES (106, 'MIE', '17:30');
INSERT INTO HORARIO_CLASE VALUES (106, 'VIE', '17:30');
INSERT INTO HORARIO_CLASE VALUES (107, 'LUN', '18:00');
INSERT INTO HORARIO_CLASE VALUES (108, 'DOM', '10:00');

-- Carga de INSCRIPCION
INSERT INTO INSCRIPCION VALUES (1, 101, DATE '2026-09-01');
INSERT INTO INSCRIPCION VALUES (2, 101, DATE '2026-09-01');
INSERT INTO INSCRIPCION VALUES (3, 101, DATE '2026-09-03');
INSERT INTO INSCRIPCION VALUES (4, 101, DATE '2026-09-05');
INSERT INTO INSCRIPCION VALUES (1, 102, DATE '2026-09-02');
INSERT INTO INSCRIPCION VALUES (5, 102, DATE '2026-09-04');
INSERT INTO INSCRIPCION VALUES (2, 103, DATE '2026-09-02');
INSERT INTO INSCRIPCION VALUES (6, 103, DATE '2026-09-06');
INSERT INTO INSCRIPCION VALUES (7, 103, DATE '2026-09-07');
INSERT INTO INSCRIPCION VALUES (3, 104, DATE '2026-09-03');
INSERT INTO INSCRIPCION VALUES (8, 104, DATE '2026-09-08');
INSERT INTO INSCRIPCION VALUES (9, 104, DATE '2026-09-08');
INSERT INTO INSCRIPCION VALUES (10, 104, DATE '2026-09-10');
INSERT INTO INSCRIPCION VALUES (8, 105, DATE '2026-09-09');
INSERT INTO INSCRIPCION VALUES (11, 105, DATE '2026-09-11');
INSERT INTO INSCRIPCION VALUES (4, 106, DATE '2026-09-05');
INSERT INTO INSCRIPCION VALUES (9, 106, DATE '2026-09-12');
INSERT INTO INSCRIPCION VALUES (5, 107, DATE '2026-09-04');
INSERT INTO INSCRIPCION VALUES (10, 107, DATE '2026-09-10');
INSERT INTO INSCRIPCION VALUES (11, 107, DATE '2026-09-11');

-- Carga de INSTALACION
INSERT INTO INSTALACION VALUES (1, 'Piscina cubierta', 'Piscina', 30);
INSERT INTO INSTALACION VALUES (2, 'Cancha de tenis 1', 'Cancha de tenis', 4);
INSERT INTO INSTALACION VALUES (3, 'Cancha de tenis 2', 'Cancha de tenis', 4);
INSERT INTO INSTALACION VALUES (4, 'Sala de pesas', 'Sala de pesas', 20);
INSERT INTO INSTALACION VALUES (5, 'Pista de padel', 'Pista de padel', 4);
INSERT INTO INSTALACION VALUES (6, 'Sala polivalente', 'Sala', 15);

-- Carga de RESERVA
INSERT INTO RESERVA VALUES (1001, DATE '2026-11-09', '10:00', 60, 'CONFIRMADA', 1, 2);
INSERT INTO RESERVA VALUES (1002, DATE '2026-11-09', '11:00', 60, 'CONFIRMADA', 4, 2);
INSERT INTO RESERVA VALUES (1003, DATE '2026-11-09', '10:00', 90, 'CONFIRMADA', 9, 3);
INSERT INTO RESERVA VALUES (1004, DATE '2026-11-09', '18:00', 60, 'PENDIENTE', 2, 1);
INSERT INTO RESERVA VALUES (1005, DATE '2026-11-10', '09:00', 45, 'CONFIRMADA', 3, 4);
INSERT INTO RESERVA VALUES (1006, DATE '2026-11-10', '17:00', 60, 'CANCELADA', 5, 5);
INSERT INTO RESERVA VALUES (1007, DATE '2026-11-10', '17:00', 60, 'CONFIRMADA', 6, 5);
INSERT INTO RESERVA VALUES (1008, DATE '2026-11-11', '19:00', 90, 'CONFIRMADA', 7, 2);
INSERT INTO RESERVA VALUES (1009, DATE '2026-11-11', '19:30', 60, 'PENDIENTE', 12, 3);
INSERT INTO RESERVA VALUES (1010, DATE '2026-11-12', '08:00', 120, 'CONFIRMADA', 8, 1);
INSERT INTO RESERVA VALUES (1011, DATE '2026-11-12', '12:00', 60, 'CANCELADA', 10, 4);
INSERT INTO RESERVA VALUES (1012, DATE '2026-11-13', '20:00', 60, 'CONFIRMADA', 1, 5);
INSERT INTO RESERVA VALUES (1013, DATE '2026-11-14', '10:30', 60, 'PENDIENTE', 11, 3);
INSERT INTO RESERVA VALUES (1014, DATE '2026-11-14', '11:00', 45, 'CONFIRMADA', 2, 4);
INSERT INTO RESERVA VALUES (1015, DATE '2026-11-15', '09:00', 60, 'CONFIRMADA', 4, 1);

COMMIT;
