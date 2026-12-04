<div align="center">

# 🎓 Field Training Management System

**A relational database system for managing student internships — built with MySQL.**

[![mysql](https://github.com/yomnaElmenawy/DataBase-Project/actions/workflows/tests.yml/badge.svg)](https://github.com/yomnaElmenawy/DataBase-Project/actions/workflows/tests.yml)
[![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?style=flat-square&logo=mysql&logoColor=white)](https://www.mysql.com)
[![SQL](https://img.shields.io/badge/SQL-DDL%20%2B%20DML-orange?style=flat-square)](#)
[![License](https://img.shields.io/badge/License-MIT-yellow?style=flat-square)](LICENSE)

[Overview](#-overview) · [Schema](#-database-schema) · [Setup](#-setup) · [Queries](#-analytical-queries) · [Views](#-views) · [Stored Procedure](#-stored-procedure)

</div>

---

## 📌 Overview

The **Field Training Management System** is a relational database designed to track and manage university student internships end-to-end. It handles student records, host organizations, assigned coordinators and mentors, internship periods, evaluations, and submitted reports — all in a normalized MySQL schema.

This project was built as part of a database course (Phase 5), covering schema design, data modeling, analytical queries, views, and stored procedures.

---

## 🗄️ Database Schema

**Database name:** `field_training_2`

### Tables

| Table | Primary Key | Description |
|---|---|---|
| `AllStudents` | `student_id` | Student records with GPA and requirement status |
| `coordinator` | `coordinator_id` | University staff managing internship placements |
| `organization` | `org_id` | Host companies with approval status |
| `mentors` | `mentor_id` | Industry mentors assigned per organization |
| `internship` | `internship_id` | Internship periods linking org, mentor, and coordinator |
| `student_internship` | `(student_id, internship_id)` | Many-to-many junction: students ↔ internships |
| `evaluator` | `evaluator_id` | People who assess student performance |
| `evaluation` | `evaluation_id` | Scores and comments per internship |
| `report` | `report_id` | Initial / Midterm / Final reports submitted per internship |

### Entity Relationships

```
coordinator ──< organization ──< mentors
                    │
                    └──< internship >──┐
                                       ├── student_internship >── AllStudents
                                       ├── evaluation >── evaluator
                                       └── report >── evaluator
```

### Key Schema Decisions

- `student_internship` is a **junction table** with a composite primary key `(student_id, internship_id)`, supporting many-to-many relationships between students and internships.
- `internship` holds foreign keys to `mentors`, `coordinator`, and `organization` — it is the central linking table.
- `evaluation.final_score` is nullable (`DECIMAL(5,2)`) to allow pending evaluations.
- `report.type` distinguishes report stages: `Initial`, `Midterm` and `Final`.

---

## 📁 Project Structure

```
DataBase-Project/
├── sql/
│   ├── setup.sql           # Runs 01, 02, 04 and 05 in order
│   ├── 01_schema.sql       # Database + 9 tables (safe to re-run)
│   ├── 02_load_data.sql    # Loads the CSVs from data/
│   ├── 03_queries.sql      # 6 analytical queries
│   ├── 04_views.sql        # 5 role-based views
│   └── 05_procedures.sql   # GetStudentDetailsById
├── data/                   # Sample data, one CSV per table
└── docs/
    └── Project Report.docx
```

---

## ⚙️ Setup

### Prerequisites

- MySQL 8.0 or later (views use window functions)
- MySQL command-line client or MySQL Workbench

### 1 — Clone

```bash
git clone https://github.com/yomnaElmenawy/DataBase-Project.git
cd DataBase-Project
```

### 2 — Build the database (one command)

Run from the repository root so the CSV paths resolve:

```bash
mysql --local-infile=1 -u root -p < sql/setup.sql
```

This creates the schema, loads every CSV in foreign-key order, and creates the views and stored procedure. If `LOCAL INFILE` is disabled on your server, run `SET GLOBAL local_infile = 1;` as an admin first, or import the CSVs with Workbench's **Table Data Import Wizard** in this order: AllStudents → coordinator → organization → mentors → internship → student_internship → evaluator → evaluation → report.

### 3 — Run the analytical queries

```bash
mysql -u root -p < sql/03_queries.sql
```

### ⚠️ Known data issue

26 rows in `data/internship.csv` reference `org_id` 51–70, which do not exist in `data/organization.csv` (it only has IDs 1–50). MySQL skips these rows with a warning during loading, along with the student, evaluation and report rows that depend on them. The load script prints those warnings so the gap is visible.

---

## 🔍 Analytical Queries

The project includes **6 analytical queries** (`sql/03_queries.sql`) that answer real business questions. "This semester" is measured back from `@as_of_date`, which defaults to `2025-05-14` (the end of the sample data); set it to `CURDATE()` for live data.

| # | Question |
|---|---|
| 1 | Which organizations have the **highest number of students** interning this semester? |
| 2 | Which organizations have **hosted the most internships** over the past three semesters (18 months)? |
| 3 | Which coordinators are **managing the most students** this semester? |
| 4 | How does **grade distribution compare** across different organizations (avg / min / max)? |
| 5 | Which students have the **highest internship grades** in each field of study? (top-ranked per field via `RANK()`) |
| 6 | Which students have **completed their internships** this semester, and when? |

### Example — Top student per field of study (window function)

```sql
SELECT field_of_study, student_id, student_name, avg_grade
FROM (
    SELECT m.department AS field_of_study, s.student_id, s.name AS student_name,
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
WHERE grade_rank = 1;
```

### Example — Grade distribution by organization

```sql
SELECT o.org_id, o.name AS organization_name,
       ROUND(AVG(e.final_score), 2) AS avg_grade,
       MIN(e.final_score) AS min_grade,
       MAX(e.final_score) AS max_grade,
       COUNT(e.evaluation_id) AS grade_count
FROM organization o
JOIN internship i ON o.org_id = i.org_id
JOIN evaluation e ON i.internship_id = e.internship_id
WHERE e.final_score IS NOT NULL
GROUP BY o.org_id, o.name
ORDER BY avg_grade DESC;
```

> Evaluations belong to internships, so this query does not join through `student_internship`. Joining through it would repeat each grade once per student and inflate the count.

---

## 👁️ Views

Five role-based views are defined to restrict what each user type sees:

| View | Audience | Shows |
|---|---|---|
| `AdminView` | Administrators | All students, orgs, dates, scores, latest report |
| `CoordinatorView` | Coordinators | Their assigned orgs, student counts, internship dates |
| `StudentView` | Students | Their own internship, org, score, and report info |
| `MentorView` | Mentors | Their students' internship details and evaluations |
| `EvaluatorView` | Evaluators | Students they evaluated with scores and comments |

### Example — Query the Admin view

```sql
SELECT * FROM AdminView;
```

### Example — Query for a specific coordinator

```sql
SELECT * FROM CoordinatorView
WHERE coordinator_id = 8;
```

> **Note:** The views find each internship's latest report with `ROW_NUMBER() OVER (PARTITION BY internship_id ...)`, a single pass instead of a correlated subquery per row.

---

## 📦 Stored Procedure

### `GetStudentDetailsById`

Returns a full profile for a student by their ID — internship, organization, mentor, coordinator, evaluation score, report count, and latest report date.

```sql
CALL GetStudentDetailsById(4);
```

**Returns:**

| Column | Description |
|---|---|
| `student_id` | Student identifier |
| `student_name` | Student full name |
| `organization_name` | Host company name |
| `start_date` / `end_date` | Internship period |
| `mentor_name` | Assigned industry mentor |
| `coordinator_name` | University coordinator |
| `final_score` | Evaluation grade |
| `evaluation_comments` | Evaluator feedback |
| `report_count` | Number of reports submitted (Initial / Midterm / Final) |
| `latest_report_date` | Date of most recent report |

**Error handling:** Raises `SQLSTATE '45000'` with a descriptive message if the student ID does not exist.

```sql
-- Example: invalid ID
CALL GetStudentDetailsById(9999);
-- ERROR: Invalid student_id: Student does not exist
```

---

## 📊 Data Model Summary

```
AllStudents        coordinator
    │                   │
    │              organization
    │                   │
    │               mentors
    │                   │
    └── student_internship ── internship ──┬── evaluation ── evaluator
                                           └── report     ── evaluator
```

All foreign keys enforce referential integrity. Cascade rules follow MySQL defaults (RESTRICT on delete).

---

## 📄 License

MIT © 2025 — Built for a Database Systems course, Phase 5.
