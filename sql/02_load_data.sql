-- ============================================================
-- 02_load_data.sql — Load the sample CSVs from data/
--
-- Run from the repository root so the relative paths resolve:
--   mysql --local-infile=1 -u root -p < sql/02_load_data.sql
-- (The server also needs: SET GLOBAL local_infile = 1;)
--
-- Tables are loaded parent-first so foreign keys are satisfied.
-- Alternative: MySQL Workbench > right-click table > Table Data Import Wizard.
-- ============================================================

USE field_training_2;

LOAD DATA LOCAL INFILE 'data/AllStudents.csv' INTO TABLE AllStudents
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
    (student_id, name, email, requirement, final_GPA);

LOAD DATA LOCAL INFILE 'data/coordinator.csv' INTO TABLE coordinator
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
    (coordinator_id, name, contact_information);

LOAD DATA LOCAL INFILE 'data/organization.csv' INTO TABLE organization
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
    (org_id, name, approval_status, company_details, coordinator_id);

LOAD DATA LOCAL INFILE 'data/mentors.csv' INTO TABLE mentors
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
    (mentor_id, name, contact_information, department, position, org_id);

LOAD DATA LOCAL INFILE 'data/internship.csv' INTO TABLE internship
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
    (internship_id, approved_by, start_date, end_date, mentor_id, coordinator_id, org_id);

-- KNOWN DATA ISSUE: 26 rows in internship.csv use org_id 51-70, but
-- organization.csv only contains org_id 1-50. LOAD DATA LOCAL skips rows
-- that break a foreign key and reports them as warnings (shown below);
-- related student_internship / evaluation / report rows are skipped too.
SHOW WARNINGS LIMIT 30;

LOAD DATA LOCAL INFILE 'data/student_internship.csv' INTO TABLE student_internship
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
    (student_id, internship_id);

LOAD DATA LOCAL INFILE 'data/evaluator.csv' INTO TABLE evaluator
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
    (evaluator_id, name, contact_information);

LOAD DATA LOCAL INFILE 'data/evaluation.csv' INTO TABLE evaluation
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
    (evaluation_id, @final_score, comments, evaluator_id, internship_id)
    SET final_score = NULLIF(@final_score, '');

LOAD DATA LOCAL INFILE 'data/report.csv' INTO TABLE report
    FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
    (report_id, submission_date, type, evaluator_id, internship_id);

-- Quick check
SELECT 'AllStudents' AS table_name, COUNT(*) AS row_count FROM AllStudents
UNION ALL SELECT 'internship', COUNT(*) FROM internship
UNION ALL SELECT 'evaluation', COUNT(*) FROM evaluation
UNION ALL SELECT 'report', COUNT(*) FROM report;
