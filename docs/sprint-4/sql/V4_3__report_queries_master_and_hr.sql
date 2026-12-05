-- ==============================================================================
-- Migration: V4_3__report_queries_master_and_hr.sql
-- Sprint 4 Task: [S4-DBA-03] Report queries, part 1: Product Master List,
--                Active Employees, All Employees, Employee Job History
-- Author: Joe Andre Roja (DB Admin)
-- Description:
--   Creates optimized reporting views and parameterized functions for:
--     1. Product Master List (active catalog items with current effective price)
--     2. Active Employees (not separated, sepdate IS NULL)
--     3. All Employees (complete non-deleted register with Active/Inactive status)
--     4. Employee Job History (effective-dated career and salary records)
-- ==============================================================================

-- 1. Report 1 View: Product Master List (Current Price)
CREATE OR REPLACE VIEW public.v_report_product_master AS
SELECT
  p.prodcode,
  p.description,
  p.unit,
  COALESCE(
    public.get_price_as_of_date(p.prodcode, CURRENT_DATE),
    (
      SELECT ph.unitprice
      FROM public.pricehist ph
      WHERE ph.prodcode = p.prodcode
        AND ph.is_deleted = false
      ORDER BY ph.effdate DESC
      LIMIT 1
    ),
    0::numeric(12,2)
  ) AS current_price,
  (
    SELECT ph.effdate
    FROM public.pricehist ph
    WHERE ph.prodcode = p.prodcode
      AND ph.is_deleted = false
      AND ph.effdate <= CURRENT_DATE
    ORDER BY ph.effdate DESC
    LIMIT 1
  ) AS price_effdate
FROM public.product p
WHERE p.is_deleted = false
ORDER BY p.prodcode ASC;

-- 2. Report 2 View: Active Employees (Not Separated)
CREATE OR REPLACE VIEW public.v_report_active_employees AS
SELECT
  e.empno,
  e.lastname,
  e.firstname,
  e.gender,
  e.birthdate,
  e.hiredate
FROM public.employee e
WHERE e.is_deleted = false
  AND e.sepdate IS NULL
ORDER BY e.empno ASC;

-- 3. Report 3 View: All Employees (Including Separated)
CREATE OR REPLACE VIEW public.v_report_all_employees AS
SELECT
  e.empno,
  e.lastname,
  e.firstname,
  e.gender,
  e.birthdate,
  e.hiredate,
  e.sepdate,
  CASE
    WHEN e.sepdate IS NOT NULL OR e.is_deleted = true THEN 'Inactive'
    ELSE 'Active'
  END AS employment_status
FROM public.employee e
WHERE e.is_deleted = false
ORDER BY e.empno ASC;

-- 4. Report 4 View: Employee Job History
CREATE OR REPLACE VIEW public.v_report_employee_job_history AS
SELECT
  jh.empno,
  TRIM(COALESCE(e.firstname, '') || ' ' || COALESCE(e.lastname, '')) AS employee_name,
  jh.effdate,
  jh.jobcode,
  j.jobdesc,
  jh.deptcode,
  d.deptname,
  jh.salary
FROM public.jobhistory jh
JOIN public.employee e
  ON e.empno = jh.empno
 AND e.is_deleted = false
LEFT JOIN public.job j
  ON j.jobcode = jh.jobcode
LEFT JOIN public.department d
  ON d.deptcode = jh.deptcode
WHERE jh.is_deleted = false
ORDER BY jh.effdate DESC, jh.empno ASC;

-- 5. Parameterized Function: Employee Job History (optionally filtered by empno)
CREATE OR REPLACE FUNCTION public.get_report_employee_job_history(
  p_empno character varying DEFAULT NULL
)
RETURNS TABLE (
  empno character varying,
  employee_name text,
  effdate date,
  jobcode character varying,
  jobdesc character varying,
  deptcode character varying,
  deptname character varying,
  salary numeric
)
LANGUAGE sql
STABLE
AS $function$
  SELECT
    v.empno,
    v.employee_name,
    v.effdate,
    v.jobcode,
    v.jobdesc,
    v.deptcode,
    v.deptname,
    v.salary
  FROM public.v_report_employee_job_history v
  WHERE (
    p_empno IS NULL
    OR UPPER(TRIM(p_empno)) = 'ALL'
    OR UPPER(TRIM(v.empno)) = UPPER(TRIM(p_empno))
  )
  ORDER BY v.effdate DESC, v.empno ASC;
$function$;
