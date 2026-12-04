-- ============================================================
-- 01_schema.sql — Field Training Management System
-- Creates the database and all tables. Safe to re-run.
-- ============================================================

CREATE DATABASE IF NOT EXISTS field_training_2;
USE field_training_2;

-- Students
CREATE TABLE IF NOT EXISTS AllStudents (
    student_id  INT PRIMARY KEY,
    name        VARCHAR(50) NOT NULL,
    email       VARCHAR(50) NOT NULL,
    requirement TEXT,
    final_GPA   DECIMAL(4, 2)
);

-- University staff who manage placements
CREATE TABLE IF NOT EXISTS coordinator (
    coordinator_id      INT PRIMARY KEY,
    name                VARCHAR(50) NOT NULL,
    contact_information TEXT
);

-- Host companies
CREATE TABLE IF NOT EXISTS organization (
    org_id          INT PRIMARY KEY,
    name            VARCHAR(50) NOT NULL,
    approval_status VARCHAR(50) NOT NULL,
    company_details TEXT NOT NULL,
    coordinator_id  INT NOT NULL,
    FOREIGN KEY (coordinator_id) REFERENCES coordinator(coordinator_id)
);

-- Industry mentors (one organization each)
CREATE TABLE IF NOT EXISTS mentors (
    mentor_id           INT PRIMARY KEY,
    name                VARCHAR(50) NOT NULL,
    contact_information TEXT NOT NULL,
    department          VARCHAR(50) NOT NULL,
    position            VARCHAR(50) NOT NULL,
    org_id              INT NOT NULL,
    FOREIGN KEY (org_id) REFERENCES organization(org_id)
);

-- Internship periods: the central linking table
CREATE TABLE IF NOT EXISTS internship (
    internship_id  INT PRIMARY KEY,
    approved_by    VARCHAR(50) NOT NULL,
    start_date     DATE NOT NULL,
    end_date       DATE NOT NULL,
    mentor_id      INT NOT NULL,
    coordinator_id INT NOT NULL,
    org_id         INT NOT NULL,
    CHECK (end_date >= start_date),
    FOREIGN KEY (mentor_id)      REFERENCES mentors(mentor_id),
    FOREIGN KEY (coordinator_id) REFERENCES coordinator(coordinator_id),
    FOREIGN KEY (org_id)         REFERENCES organization(org_id)
);

-- Many-to-many: students <-> internships
CREATE TABLE IF NOT EXISTS student_internship (
    student_id    INT NOT NULL,
    internship_id INT NOT NULL,
    PRIMARY KEY (student_id, internship_id),
    FOREIGN KEY (student_id)    REFERENCES AllStudents(student_id),
    FOREIGN KEY (internship_id) REFERENCES internship(internship_id)
);

-- People who assess student performance
CREATE TABLE IF NOT EXISTS evaluator (
    evaluator_id        INT PRIMARY KEY,
    name                VARCHAR(50) NOT NULL,
    contact_information TEXT NOT NULL
);

-- Scores per internship (final_score NULL = pending)
CREATE TABLE IF NOT EXISTS evaluation (
    evaluation_id INT PRIMARY KEY,
    final_score   DECIMAL(5, 2),
    comments      TEXT NOT NULL,
    evaluator_id  INT NOT NULL,
    internship_id INT NOT NULL,
    FOREIGN KEY (evaluator_id)  REFERENCES evaluator(evaluator_id),
    FOREIGN KEY (internship_id) REFERENCES internship(internship_id)
);

-- Reports submitted per internship (type: Initial, Midterm, Final)
CREATE TABLE IF NOT EXISTS report (
    report_id       INT PRIMARY KEY,
    submission_date DATE NOT NULL,
    type            VARCHAR(50) NOT NULL,
    evaluator_id    INT NOT NULL,
    internship_id   INT NOT NULL,
    FOREIGN KEY (evaluator_id)  REFERENCES evaluator(evaluator_id),
    FOREIGN KEY (internship_id) REFERENCES internship(internship_id)
);

-- To start over:  DROP DATABASE field_training_2;
