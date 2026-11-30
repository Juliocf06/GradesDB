--
-- Autor: David Ruiz
-- Fecha: Noviembre de 2026
-- Descripción: Script para crear la BD de Grados
-- Se incluye en: iissi1/labs/L1 y L2 (fragmentos) y AN-B
--

DROP DATABASE IF EXISTS gradesdb;
CREATE DATABASE gradesdb;
USE gradesdb;


-- Se eliminan las tablas previas siguiendo el orden inverso de dependencias
-- FOREIGN_KEY_CHECKS = 0 desactiva la comprobación de claves ajenas mientras
-- se borran, para que el orden no provoque errores

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS grades;
DROP TABLE IF EXISTS teaching_loads;
DROP TABLE IF EXISTS students_groups;
DROP TABLE IF EXISTS students_subjects;
DROP TABLE IF EXISTS groups;
DROP TABLE IF EXISTS subjects;
DROP TABLE IF EXISTS students;
DROP TABLE IF EXISTS professors;
DROP TABLE IF EXISTS degrees;
DROP TABLE IF EXISTS people;
SET FOREIGN_KEY_CHECKS = 1;


-- Tabla: people
-- Personas: datos comunes de profesores y alumnos (superclase de la herencia)

CREATE TABLE people (
    person_id INT AUTO_INCREMENT,
    dni CHAR(9) NOT NULL,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(150) NOT NULL,
    age TINYINT NOT NULL,
    email VARCHAR(255) NOT NULL,
    PRIMARY KEY (person_id)
);


-- Tabla: professors
-- Profesores (subclase de people, una relación por clase): professor_id es la
-- PK y a la vez FK a people(person_id), así que el profesor tiene el id de su persona

CREATE TABLE professors (
    professor_id INT,
    category VARCHAR(30) NOT NULL,
    PRIMARY KEY (professor_id),
    FOREIGN KEY (professor_id) REFERENCES people(person_id)
);


-- Tabla: students
-- Alumnos (subclase de people, como professors): student_id es la PK y a la vez
-- FK a people(person_id)

CREATE TABLE students (
    student_id INT,
    access_method VARCHAR(20) NOT NULL,
    PRIMARY KEY (student_id),
    FOREIGN KEY (student_id) REFERENCES people(person_id)
);


-- Tabla: degrees
-- Grados

CREATE TABLE degrees (
    degree_id INT AUTO_INCREMENT,
    degree_name VARCHAR(80) NOT NULL,
    duration_years TINYINT NOT NULL,
    PRIMARY KEY (degree_id)
);


-- Tabla: subjects
-- Asignaturas; cada una pertenece a un grado

CREATE TABLE subjects (
    subject_id INT AUTO_INCREMENT,
    degree_id INT NOT NULL,
    subject_name VARCHAR(120) NOT NULL,
    acronym VARCHAR(12) NOT NULL,
    credits TINYINT NOT NULL,
    course TINYINT NOT NULL,
    subject_type VARCHAR(30) NOT NULL,
    PRIMARY KEY (subject_id),
    FOREIGN KEY (degree_id) REFERENCES degrees(degree_id)
);


-- Tabla: students_subjects
-- Matrículas de alumnos en asignaturas (N:M): PK subrogada y UNIQUE sobre la
-- pareja de FK, para que un alumno no se matricule dos veces en la misma asignatura

CREATE TABLE students_subjects (
    student_subject_id INT AUTO_INCREMENT,
    student_id INT NOT NULL,
    subject_id INT NOT NULL,
    PRIMARY KEY (student_subject_id),
    CONSTRAINT uq_students_subjects UNIQUE (student_id, subject_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id)
);


-- Tabla: groups
-- Grupos de teoría o laboratorio de una asignatura en un año académico.
-- ON DELETE CASCADE: al borrar una asignatura se borran también sus grupos

CREATE TABLE groups (
    group_id INT AUTO_INCREMENT,
    subject_id INT NOT NULL,
    group_name VARCHAR(40) NOT NULL,
    activity VARCHAR(15) NOT NULL,
    academic_year YEAR NOT NULL,
    PRIMARY KEY (group_id),
    FOREIGN KEY (subject_id) REFERENCES subjects(subject_id) ON DELETE CASCADE
);


-- Tabla: students_groups
-- Pertenencia de alumnos a grupos (N:M), con PK subrogada y UNIQUE sobre la
-- pareja de FK

CREATE TABLE students_groups (
    student_group_id INT AUTO_INCREMENT,
    student_id INT NOT NULL,
    group_id INT NOT NULL,
    PRIMARY KEY (student_group_id),
    CONSTRAINT uq_students_groups UNIQUE (student_id, group_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (group_id) REFERENCES groups(group_id)
);


-- Tabla: teaching_loads
-- Docencia: qué profesores imparten cada grupo y con cuántos créditos (N:M con
-- atributo), con PK subrogada y UNIQUE sobre la pareja de FK

CREATE TABLE teaching_loads (
    teaching_load_id INT AUTO_INCREMENT,
    professor_id INT NOT NULL,
    group_id INT NOT NULL,
    credits DECIMAL(4,1) NOT NULL,
    PRIMARY KEY (teaching_load_id),
    CONSTRAINT uq_teaching_loads UNIQUE (professor_id, group_id),
    FOREIGN KEY (professor_id) REFERENCES professors(professor_id),
    FOREIGN KEY (group_id) REFERENCES groups(group_id)
);


-- Tabla: grades
-- Notas de un alumno en un grupo y una convocatoria; with_honors indica si
-- tiene matrícula de honor

CREATE TABLE grades (
    grade_id INT AUTO_INCREMENT,
    student_id INT NOT NULL,
    group_id INT NOT NULL,
    grade_value DECIMAL(4,2) NOT NULL,
    exam_call VARCHAR(20) NOT NULL,
    with_honors BOOLEAN NOT NULL DEFAULT 0,
    PRIMARY KEY (grade_id),
    FOREIGN KEY (student_id) REFERENCES students(student_id),
    FOREIGN KEY (group_id) REFERENCES groups(group_id)
);


-- RESTRICCIONES (CHECK) SEGÚN EL MODELO



-- RN12: edad entre 16 y 70 años. RN14: DNI con 8 cifras y una letra
ALTER TABLE people
    ADD CONSTRAINT ck_people_rn12_age CHECK (age BETWEEN 16 AND 70),
    ADD CONSTRAINT ck_people_rn14_dni CHECK (dni REGEXP '^[0-9]{8}[A-Za-z]$');

-- Categorías de profesor permitidas
ALTER TABLE professors
    ADD CONSTRAINT ck_professors_category CHECK (
        category IN ('Ayudante','AyudanteDoctor','Titular','Catedrático')
    );

-- Vías de acceso permitidas
ALTER TABLE students
    ADD CONSTRAINT ck_students_access_method CHECK (
        access_method IN ('Selectividad','Ciclo','Mayor','Titulado','Extranjero')
    );

-- RN13: un grado dura entre 3 y 6 años
ALTER TABLE degrees
    ADD CONSTRAINT ck_degrees_rn13_duration CHECK (duration_years BETWEEN 3 AND 6);

-- RN10: una asignatura tiene 6 o 12 créditos. RN16: curso entre 1 y 6.
-- Tipos de asignatura permitidos
ALTER TABLE subjects
    ADD CONSTRAINT ck_subjects_rn10_credits CHECK (credits IN (6, 12)),
    ADD CONSTRAINT ck_subjects_rn16_course CHECK (course BETWEEN 1 AND 6),
    ADD CONSTRAINT ck_subjects_type CHECK (
        subject_type IN ('Formación Básica','Obligatoria','Optativa')
    );

-- RN15: año académico entre 2000 y 2100. Actividades permitidas
ALTER TABLE groups
    ADD CONSTRAINT ck_groups_rn15_year CHECK (academic_year BETWEEN 2000 AND 2100),
    ADD CONSTRAINT ck_groups_activity CHECK (
        activity IN ('Teoría','Laboratorio')
    );

-- Los créditos impartidos deben ser positivos
ALTER TABLE teaching_loads
    ADD CONSTRAINT ck_teaching_loads_credits CHECK (credits > 0);

-- RN11: nota entre 0 y 10.
-- RN01: solo hay matrícula de honor con un 9 o más (si with_honors = 0, la
-- condición se cumple sea cual sea la nota). Convocatorias permitidas
ALTER TABLE grades
    ADD CONSTRAINT ck_grades_rn11_value CHECK (grade_value BETWEEN 0 AND 10),
    ADD CONSTRAINT ck_grades_rn01_with_honors CHECK (
        with_honors = 0 OR grade_value >= 9
    ),
    ADD CONSTRAINT ck_grades_exam_call CHECK (
        exam_call IN ('Primera','Segunda','Tercera','Extraordinaria')
    );


-- RESTRICCIONES DE UNICIDAD (UNIQUE)

-- DNI y correo electrónico únicos
ALTER TABLE people
    ADD CONSTRAINT uq_people_dni UNIQUE (dni),
    ADD CONSTRAINT uq_people_email UNIQUE (email);

-- Nombre de grado único
ALTER TABLE degrees
    ADD CONSTRAINT uq_degrees_name UNIQUE (degree_name);

-- Nombre y acrónimo de asignatura únicos
ALTER TABLE subjects
    ADD CONSTRAINT uq_subjects_name UNIQUE (subject_name),
    ADD CONSTRAINT uq_subjects_acronym UNIQUE (acronym);

-- Una asignatura no puede tener dos grupos con el mismo nombre en un año
-- (puede haber un L1 cada año)
ALTER TABLE groups
    ADD CONSTRAINT uq_groups_name UNIQUE (subject_id, group_name, academic_year);


-- RNF01: auth.sql (L6) añade a people la contraseña y el rol de los usuarios de la aplicación,
-- que usa Silence.



-- Las funciones y los triggers de las reglas de negocio se definen,
-- respectivamente, en functions.sql y triggers.sql.