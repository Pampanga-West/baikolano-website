-- ==============================================================================
-- Migration: V3_7__backup_restore_utilities.sql
-- Sprint 3 Task: [S3-DBA-07] Database backup and restore script and documentation
-- Author: Joe Andre Roja (DB Admin)
-- Description:
--   Creates database administrative views to support backup auditing,
--   relational integrity verification, and pre/post-restoration row checks.
-- ==============================================================================

-- 1. Administrative View: Real-time table row counts
CREATE OR REPLACE VIEW public.v_database_row_counts AS
SELECT 'department'::text AS table_name, count(*) AS total_rows, count(*) FILTER (WHERE is_deleted = false) AS active_rows, count(*) FILTER (WHERE is_deleted = true) AS inactive_rows FROM public.department
UNION ALL
SELECT 'job', count(*), count(*) FILTER (WHERE is_deleted = false), count(*) FILTER (WHERE is_deleted = true) FROM public.job
UNION ALL
SELECT 'employee', count(*), count(*) FILTER (WHERE is_deleted = false), count(*) FILTER (WHERE is_deleted = true) FROM public.employee
UNION ALL
SELECT 'jobhistory', count(*), count(*) FILTER (WHERE is_deleted = false), count(*) FILTER (WHERE is_deleted = true) FROM public.jobhistory
UNION ALL
SELECT 'customer', count(*), count(*) FILTER (WHERE is_deleted = false), count(*) FILTER (WHERE is_deleted = true) FROM public.customer
UNION ALL
SELECT 'product', count(*), count(*) FILTER (WHERE is_deleted = false), count(*) FILTER (WHERE is_deleted = true) FROM public.product
UNION ALL
SELECT 'pricehist', count(*), count(*) FILTER (WHERE is_deleted = false), count(*) FILTER (WHERE is_deleted = true) FROM public.pricehist
UNION ALL
SELECT 'sales', count(*), count(*) FILTER (WHERE is_deleted = false), count(*) FILTER (WHERE is_deleted = true) FROM public.sales
UNION ALL
SELECT 'salesdetail', count(*), count(*) FILTER (WHERE is_deleted = false), count(*) FILTER (WHERE is_deleted = true) FROM public.salesdetail
UNION ALL
SELECT 'payment', count(*), count(*) FILTER (WHERE is_deleted = false), count(*) FILTER (WHERE is_deleted = true) FROM public.payment
UNION ALL
SELECT 'app_user', count(*), count(*) FILTER (WHERE blocked = false), count(*) FILTER (WHERE blocked = true) FROM public.app_user
UNION ALL
SELECT 'audit_log', count(*), count(*), 0 FROM public.audit_log;

-- 2. Administrative View: Foreign Key Integrity Check
CREATE OR REPLACE VIEW public.v_database_integrity_summary AS
SELECT
  'jobhistory -> employee'::text AS relationship,
  count(*) AS orphan_count
FROM public.jobhistory jh
LEFT JOIN public.employee e ON jh.empno = e.empno
WHERE e.empno IS NULL

UNION ALL

SELECT
  'jobhistory -> job',
  count(*)
FROM public.jobhistory jh
LEFT JOIN public.job j ON jh.jobcode = j.jobcode
WHERE j.jobcode IS NULL

UNION ALL

SELECT
  'jobhistory -> department',
  count(*)
FROM public.jobhistory jh
LEFT JOIN public.department d ON jh.deptcode = d.deptcode
WHERE d.deptcode IS NULL

UNION ALL

SELECT
  'pricehist -> product',
  count(*)
FROM public.pricehist ph
LEFT JOIN public.product p ON ph.prodcode = p.prodcode
WHERE p.prodcode IS NULL

UNION ALL

SELECT
  'salesdetail -> sales',
  count(*)
FROM public.salesdetail sd
LEFT JOIN public.sales s ON sd.transno = s.transno
WHERE s.transno IS NULL

UNION ALL

SELECT
  'sales -> customer',
  count(*)
FROM public.sales s
LEFT JOIN public.customer c ON s.custno = c.custno
WHERE c.custno IS NULL

UNION ALL

SELECT
  'payment -> sales',
  count(*)
FROM public.payment pay
LEFT JOIN public.sales s ON pay.transno = s.transno
WHERE s.transno IS NULL;
