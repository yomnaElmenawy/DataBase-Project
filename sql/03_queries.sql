-- ============================================================
-- 03_queries.sql — Six analytical queries
--
-- "This semester" is measured back from @as_of_date. The sample data
-- ends in April 2025, so the default reproduces the project report.
-- For live data use:  SET @as_of_date = CURDATE();
--
-- A semester is treated as 6 months; "past three semesters" as 18 months.
-- Groups use the id as well as the name so two organizations (or
-- coordinators) that share a name are never merged.
-- ============================================================

USE field_training_2;
SET @as_of_date = '2025-05-14';

-- 1. Which organizations have the highest number of students interning this semester?
SELECT o.org_id,
       o.name AS organization_name,
       COUNT(si.student_id) AS student_count
FROM organization o
JOIN internship i          ON o.org_id = i.org_id
JOIN student_internship si ON i.internship_id = si.internship_id
WHERE i.start_date >= DATE_SUB(@as_of_date, INTERVAL 6 MONTH)
  AND i.start_date <= @as_of_date
GROUP BY o.org_id, o.name
ORDER BY student_count DESC, o.name;


-- 2. Which organizations have hosted the most internships over the past three semesters?
SELECT o.org_id,
       o.name AS organization_name,
       COUNT(i.internship_id) AS internship_count
FROM organization o
JOIN internship i ON o.org_id = i.org_id
WHERE i.start_date >= DATE_SUB(@as_of_date, INTERVAL 18 MONTH)
  AND i.start_date <= @as_of_date
GROUP BY o.org_id, o.name
ORDER BY internship_count DESC, o.name;


-- 3. Which internship coordinators are managing the highest number of students this semester?
SELECT c.coordinator_id,
       c.name AS coordinator_name,
       COUNT(DISTINCT si.student_id) AS student_count
FROM coordinator c
JOIN internship i          ON c.coordinator_id = i.coordinator_id
JOIN student_internship si ON i.internship_id = si.internship_id
WHERE i.start_date >= DATE_SUB(@as_of_date, INTERVAL 6 MONTH)
  AND i.start_date <= @as_of_date
GROUP BY c.coordinator_id, c.name
ORDER BY student_count DESC, c.name;


-- 4. How does the distribution of internship grades compare across organizations?
-- Evaluations belong to internships, so we do NOT join through students here:
-- doing so repeats each evaluation once per student and inflates grade_count.
SELECT o.org_id,
       o.name AS organization_name,
       ROUND(AVG(e.final_score), 2) AS avg_grade,
       MIN(e.final_score)           AS min_grade,
       MAX(e.final_score)           AS max_grade,
       COUNT(e.evaluation_id)       AS grade_count
FROM organization o
JOIN internship i ON o.org_id = i.org_id
JOIN evaluation e ON i.internship_id = e.internship_id
WHERE e.final_score IS NOT NULL
GROUP BY o.org_id, o.name
ORDER BY avg_grade DESC;


-- 5. Which students have the highest overall internship grades in each field of study?
-- Field of study = the mentor's department. RANK() keeps ties.
SELECT field_of_study, student_id, student_name, avg_grade
FROM (
    SELECT m.department AS field_of_study,
           s.student_id,
           s.name AS student_name,
           ROUND(AVG(e.final_score), 2) AS avg_grade,
           RANK() OVER (PARTITION BY m.department ORDER BY AVG(e.final_score) DESC) AS grade_rank
    FROM AllStudents s
    JOIN student_internship si ON s.student_id = si.student_id
    JOIN internship i          ON si.internship_id = i.internship_id
    JOIN mentors m             ON i.mentor_id = m.mentor_id
    JOIN evaluation e          ON i.internship_id = e.internship_id
    WHERE e.final_score IS NOT NULL
    GROUP BY m.department, s.student_id, s.name
) ranked
WHERE grade_rank = 1
ORDER BY field_of_study;


-- 6. Which students have completed their internships this semester, and when did they end?
SELECT s.student_id,
       s.name     AS student_name,
       i.end_date AS internship_end_date
FROM AllStudents s
JOIN student_internship si ON s.student_id = si.student_id
JOIN internship i          ON si.internship_id = i.internship_id
WHERE i.end_date >= DATE_SUB(@as_of_date, INTERVAL 6 MONTH)
  AND i.end_date <= @as_of_date
ORDER BY i.end_date DESC, s.name;
