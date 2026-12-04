-- ============================================================
-- setup.sql — Build everything in one go.
-- Run from the repository root:
--   mysql --local-infile=1 -u root -p < sql/setup.sql
-- ============================================================
SOURCE sql/01_schema.sql;
SOURCE sql/02_load_data.sql;
SOURCE sql/04_views.sql;
SOURCE sql/05_procedures.sql;
-- Then explore:  SOURCE sql/03_queries.sql;
