-- ============================================================
-- 05_procedures.sql — Stored procedures. Safe to re-run.
-- ============================================================

USE field_training_2;

DROP PROCEDURE IF EXISTS GetStudentDetailsById;

DELIMITER //

-- Full profile of one student: placement, mentor, coordinator,
-- evaluation and a report summary.
CREATE PROCEDURE GetStudentDetailsById (
    IN input_student_id INT
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM AllStudents WHERE student_id = input_student_id) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid student_id: Student does not exist';
    END IF;

    SELECT
        s.student_id,
        s.name     AS student_name,
        o.name     AS organization_name,
        i.start_date,
        i.end_date,
        m.name     AS mentor_name,
        c.name     AS coordinator_name,
        e.final_score,
        e.comments AS evaluation_comments,
        -- The data uses Initial / Midterm / Final reports (there are no
        -- "Weekly" ones), so count every report submitted.
        (SELECT COUNT(*)
           FROM report r
          WHERE r.internship_id = i.internship_id) AS report_count,
        (SELECT MAX(r2.submission_date)
           FROM report r2
          WHERE r2.internship_id = i.internship_id) AS latest_report_date
    FROM AllStudents s
    LEFT JOIN student_internship si ON s.student_id = si.student_id
    LEFT JOIN internship i          ON si.internship_id = i.internship_id
    LEFT JOIN organization o        ON i.org_id = o.org_id
    LEFT JOIN mentors m             ON i.mentor_id = m.mentor_id
    LEFT JOIN coordinator c         ON i.coordinator_id = c.coordinator_id
    LEFT JOIN evaluation e          ON i.internship_id = e.internship_id
    WHERE s.student_id = input_student_id;
END //

DELIMITER ;

-- Examples:
-- CALL GetStudentDetailsById(4);
-- CALL GetStudentDetailsById(9999);  -- raises: Invalid student_id
