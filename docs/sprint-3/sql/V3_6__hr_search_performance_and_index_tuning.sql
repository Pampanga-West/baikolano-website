-- ==============================================================================
-- Migration: V3_6__hr_search_performance_and_index_tuning.sql
-- Sprint 3 Task: [S3-DBA-06] Search performance check and index tuning for HR module
-- Author: Joe Andre Roja (DB Admin)
-- Description:
--   Configures high-performance indexes across employee, department, and job tables:
--     1. Trigram GIN indexes (via pg_trgm) for fuzzy/substring search (ILIKE '%term%')
--        on employee names, department names, and job titles.
--     2. B-Tree pattern-ops indexes (varchar_pattern_ops) for anchored prefix searches
--        (LIKE 'term%') on employee codes, employee names, dept names, and job titles.
--     3. Partial composite indexes for filtered active records and hiredate sorting.
--     4. Optimizer statistics refresh via ANALYZE.
-- ==============================================================================

-- 1. Ensure pg_trgm extension is active
CREATE EXTENSION IF NOT EXISTS pg_trgm;

-- 2. Trigram GIN indexes for substring / fuzzy searches (e.g. ILIKE '%term%')
CREATE INDEX IF NOT EXISTS idx_employee_firstname_trgm
  ON public.employee
  USING gin (firstname gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_employee_lastname_trgm
  ON public.employee
  USING gin (lastname gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_department_deptname_trgm
  ON public.department
  USING gin (deptname gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_job_jobdesc_trgm
  ON public.job
  USING gin (jobdesc gin_trgm_ops);

-- 3. B-Tree pattern-ops indexes for anchored prefix searches (e.g. LIKE 'term%')
CREATE INDEX IF NOT EXISTS idx_employee_empno_pattern
  ON public.employee (empno varchar_pattern_ops);

CREATE INDEX IF NOT EXISTS idx_employee_firstname_pattern
  ON public.employee (firstname varchar_pattern_ops);

CREATE INDEX IF NOT EXISTS idx_employee_lastname_pattern
  ON public.employee (lastname varchar_pattern_ops);

CREATE INDEX IF NOT EXISTS idx_department_deptname_pattern
  ON public.department (deptname varchar_pattern_ops);

CREATE INDEX IF NOT EXISTS idx_job_jobdesc_pattern
  ON public.job (jobdesc varchar_pattern_ops);

-- 4. Composite & Partial indexes for active employee queries and reports
CREATE INDEX IF NOT EXISTS idx_employee_active_names
  ON public.employee (lastname, firstname)
  WHERE (is_deleted = false);

CREATE INDEX IF NOT EXISTS idx_employee_hiredate_active
  ON public.employee (hiredate DESC)
  WHERE (is_deleted = false);

-- 5. Refresh optimizer statistics
ANALYZE public.employee;
ANALYZE public.department;
ANALYZE public.job;
ANALYZE public.jobhistory;
