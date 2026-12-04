-- ============================================================
-- 04_views.sql — Role-based views. Safe to re-run.
--
-- latest_report: one row per internship holding its most recent report,
-- picked with ROW_NUMBER() (one pass) instead of a correlated subquery.
-- Requires MySQL 8.0+.
-- ============================================================

USE field_training_2;

-- AdminView: every student placement with score and latest report
CREATE OR REPLACE VIEW AdminView AS
SELECT
    s.student_id,
    s.name            AS student_name,
    o.name            AS organization_name,
    i.start_date,
    i.end_date,
    e.final_score,
    r.submission_date AS latest_report_date,
    r.type            AS report_type
FROM AllStudents s
JOIN student_internship si ON s.student_id = si.student_id
JOIN internship i          ON si.internship_id = i.internship_id
JOIN organization o        ON i.org_id = o.org_id
LEFT JOIN evaluation e     ON i.internship_id = e.internship_id
LEFT JOIN (
    SELECT internship_id, submission_date, type,
           ROW_NUMBER() OVER (PARTITION BY internship_id
                              ORDER BY submission_date DESC, report_id DESC) AS rn
    FROM report
) r ON i.internship_id = r.internship_id AND r.rn = 1;


-- CoordinatorView: student counts per coordinator, organization and period
CREATE OR REPLACE VIEW CoordinatorView AS
SELECT
    c.coordinator_id,
    c.name AS coordinator_name,
    o.name AS organization_name,
    COUNT(si.student_id) AS student_count,
    i.start_date,
    i.end_date
FROM coordinator c
JOIN internship i          ON c.coordinator_id = i.coordinator_id
JOIN organization o        ON i.org_id = o.org_id
JOIN student_internship si ON i.internship_id = si.internship_id
GROUP BY c.coordinator_id, c.name, o.org_id, o.name, i.internship_id, i.start_date, i.end_date;


-- StudentView: a student's own placement (filter by student_id in the app)
CREATE OR REPLACE VIEW StudentView AS
SELECT
    s.student_id,
    s.name            AS student_name,
    o.name            AS organization_name,
    i.start_date,
    i.end_date,
    e.final_score,
    r.submission_date AS latest_report_date,
    r.type            AS report_type
FROM AllStudents s
JOIN student_internship si ON s.student_id = si.student_id
JOIN internship i          ON si.internship_id = i.internship_id
JOIN organization o        ON i.org_id = o.org_id
LEFT JOIN evaluation e     ON i.internship_id = e.internship_id
LEFT JOIN (
    SELECT internship_id, submission_date, type,
           ROW_NUMBER() OVER (PARTITION BY internship_id
                              ORDER BY submission_date DESC, report_id DESC) AS rn
    FROM report
) r ON i.internship_id = r.internship_id AND r.rn = 1;


-- MentorView: the students a mentor supervises
CREATE OR REPLACE VIEW MentorView AS
SELECT
    m.mentor_id,
    m.name            AS mentor_name,
    s.student_id,
    s.name            AS student_name,
    o.name            AS organization_name,
    i.start_date,
    i.end_date,
    e.final_score,
    r.submission_date AS latest_report_date,
    r.type            AS report_type
FROM mentors m
JOIN internship i          ON m.mentor_id = i.mentor_id
JOIN student_internship si ON i.internship_id = si.internship_id
JOIN AllStudents s         ON si.student_id = s.student_id
JOIN organization o        ON i.org_id = o.org_id
LEFT JOIN evaluation e     ON i.internship_id = e.internship_id
LEFT JOIN (
    SELECT internship_id, submission_date, type,
           ROW_NUMBER() OVER (PARTITION BY internship_id
                              ORDER BY submission_date DESC, report_id DESC) AS rn
    FROM report
) r ON i.internship_id = r.internship_id AND r.rn = 1;


-- EvaluatorView: students an evaluator has assessed
CREATE OR REPLACE VIEW EvaluatorView AS
SELECT
    ev.evaluator_id,
    ev.name     AS evaluator_name,
    s.student_id,
    s.name      AS student_name,
    o.name      AS organization_name,
    i.start_date,
    i.end_date,
    e.final_score,
    e.comments  AS evaluation_comments
FROM evaluator ev
JOIN evaluation e          ON ev.evaluator_id = e.evaluator_id
JOIN internship i          ON e.internship_id = i.internship_id
JOIN student_internship si ON i.internship_id = si.internship_id
JOIN AllStudents s         ON si.student_id = s.student_id
JOIN organization o        ON i.org_id = o.org_id;

-- Examples:
-- SELECT * FROM AdminView;
-- SELECT * FROM CoordinatorView WHERE coordinator_id = 8;
-- SELECT * FROM StudentView WHERE student_id = 4;
