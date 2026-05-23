<div align="center">

# 🎓 Field Training Management System

**A relational database system for managing student internships — built with MySQL.**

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
| `report` | `report_id` | Weekly/final reports submitted per internship |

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
- `report.type` supports values like `Weekly` and `Final` to distinguish report categories.

---

## 📁 Project Structure

```
database_project/
├── phase 5/
│   ├── phase5.sql              # Full schema + queries + views + stored procedure
│   ├── AllStudents.csv         # Sample student data
│   ├── coordinator.csv         # Sample coordinator data
│   ├── organization_big.csv    # Sample organization data
│   ├── mentors_big.csv         # Sample mentor data
│   ├── internship.csv          # Sample internship data
│   ├── student_internship.csv  # Sample junction table data
│   ├── evaluator.csv           # Sample evaluator data
│   ├── evaluation.csv          # Sample evaluation data
│   └── report.csv              # Sample report data
├── phase5-DIS.sql              # Alternate version with ROW_NUMBER() window function
└── last last.docx              # Project report/documentation
```

---

## ⚙️ Setup

### Prerequisites

- MySQL 8.0 or later
- MySQL Workbench (recommended) or any MySQL client

### 1 — Create the database

```sql
CREATE DATABASE field_training_2;
USE field_training_2;
```

Or run the full script:

```bash
mysql -u root -p < "phase 5/phase5.sql"
```

### 2 — Load sample data

Import the CSV files in this order (to respect foreign key constraints):

```
1. AllStudents.csv
2. coordinator.csv
3. organization_big.csv
4. mentors_big.csv
5. internship.csv
6. student_internship.csv
7. evaluator.csv
8. evaluation.csv
9. report.csv
```

In MySQL Workbench: right-click the table → **Table Data Import Wizard** → select the matching CSV.

### 3 — Verify

```sql
SELECT COUNT(*) FROM AllStudents;
SELECT COUNT(*) FROM internship;
```

---

## 🔍 Analytical Queries

The project includes **6 analytical queries** that answer real business questions:

| # | Question |
|---|---|
| 1 | Which organizations have the **highest number of students** interning this semester? |
| 2 | Which organizations have **hosted the most internships** over the past three semesters? |
| 3 | Which coordinators are **managing the most students** this semester? |
| 4 | How does **grade distribution compare** across different organizations? |
| 5 | Which students have the **highest internship grades** in each field of study? |
| 6 | Which students have **completed their internships** this semester, and when? |

### Example — Top organizations by student count

```sql
SELECT o.name AS organization_name, COUNT(si.student_id) AS student_count
FROM organization o
JOIN internship i ON o.org_id = i.org_id
JOIN student_internship si ON i.internship_id = si.internship_id
WHERE i.start_date >= DATE_SUB(CURDATE(), INTERVAL 6 MONTH)
GROUP BY o.name
ORDER BY student_count DESC;
```

### Example — Grade distribution by organization

```sql
SELECT o.name AS organization_name,
       AVG(e.final_score) AS avg_grade,
       COUNT(e.evaluation_id) AS grade_count
FROM organization o
JOIN internship i ON o.org_id = i.org_id
JOIN student_internship si ON i.internship_id = si.internship_id
JOIN evaluation e ON i.internship_id = e.internship_id
WHERE e.final_score IS NOT NULL
GROUP BY o.name
ORDER BY avg_grade DESC;
```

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
WHERE coordinator_name = 'Jane Smith';
```

> **Note:** `phase5-DIS.sql` contains an improved `AdminView` that uses `ROW_NUMBER() OVER (PARTITION BY ...)` instead of a correlated subquery for better performance on large datasets.

---

## 📦 Stored Procedure

### `GetStudentDetailsById`

Returns a full profile for a student by their ID — internship, organization, mentor, coordinator, evaluation score, weekly report count, and latest report date.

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
| `weekly_report_count` | Number of weekly reports submitted |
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
