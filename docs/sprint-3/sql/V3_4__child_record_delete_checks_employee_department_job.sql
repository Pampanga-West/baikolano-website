-- ============================================================================
-- V3_4__child_record_delete_checks_employee_department_job.sql
-- Sprint 3 Deliverable: [S3-DBA-04] Verify child-record delete checks for employee, department, job
-- Author: Joe Andre Roja (DBA)
-- ============================================================================

-- 1. Employee Child-Record Pre-flight Check Function
CREATE OR REPLACE FUNCTION public.check_employee_can_delete(p_empno character varying)
RETURNS TABLE (
  can_delete boolean,
  child_count bigint,
  message text,
  sales_count bigint,
  jobhistory_count bigint,
  user_count bigint
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  v_sales_count bigint := 0;
  v_jobhistory_count bigint := 0;
  v_user_count bigint := 0;
  v_total bigint := 0;
BEGIN
  -- Count active sales orders referencing this employee
  SELECT COUNT(*) INTO v_sales_count
  FROM public.sales
  WHERE empno = p_empno AND is_deleted = false;

  -- Count active job history records for this employee
  SELECT COUNT(*) INTO v_jobhistory_count
  FROM public.jobhistory
  WHERE empno = p_empno AND is_deleted = false;

  -- Count active linked app_user accounts for this employee
  SELECT COUNT(*) INTO v_user_count
  FROM public.app_user
  WHERE empno = p_empno AND blocked = false;

  v_total := v_sales_count + v_jobhistory_count + v_user_count;

  IF v_total > 0 THEN
    RETURN QUERY SELECT
      false,
      v_total,
      format(
        'Cannot delete employee %s: %s active child record(s) reference this employee (%s sales order(s), %s job history milestone(s), %s linked user account(s)).',
        p_empno, v_total, v_sales_count, v_jobhistory_count, v_user_count
      ),
      v_sales_count,
      v_jobhistory_count,
      v_user_count;
  ELSE
    RETURN QUERY SELECT
      true,
      0::bigint,
      format('Employee %s has no active child records and can be safely deleted.', p_empno),
      0::bigint,
      0::bigint,
      0::bigint;
  END IF;
END;
$$;

-- 2. Department Child-Record Pre-flight Check Function
CREATE OR REPLACE FUNCTION public.check_department_can_delete(p_deptcode character varying)
RETURNS TABLE (
  can_delete boolean,
  child_count bigint,
  message text
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  v_cnt bigint := 0;
BEGIN
  SELECT COUNT(*) INTO v_cnt
  FROM public.jobhistory
  WHERE deptcode = p_deptcode AND is_deleted = false;

  IF v_cnt > 0 THEN
    RETURN QUERY SELECT
      false,
      v_cnt,
      format('Cannot delete department %s: %s active employee job history record(s) reference this department.', p_deptcode, v_cnt);
  ELSE
    RETURN QUERY SELECT
      true,
      0::bigint,
      format('Department %s has no active child records and can be safely deleted.', p_deptcode);
  END IF;
END;
$$;

-- 3. Job Child-Record Pre-flight Check Function
CREATE OR REPLACE FUNCTION public.check_job_can_delete(p_jobcode character varying)
RETURNS TABLE (
  can_delete boolean,
  child_count bigint,
  message text
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
  v_cnt bigint := 0;
BEGIN
  SELECT COUNT(*) INTO v_cnt
  FROM public.jobhistory
  WHERE jobcode = p_jobcode AND is_deleted = false;

  IF v_cnt > 0 THEN
    RETURN QUERY SELECT
      false,
      v_cnt,
      format('Cannot delete job %s: %s active employee career assignment(s) reference this job.', p_jobcode, v_cnt);
  ELSE
    RETURN QUERY SELECT
      true,
      0::bigint,
      format('Job %s has no active child records and can be safely deleted.', p_jobcode);
  END IF;
END;
$$;

-- 4. Triggers Enforcing Soft-Delete Referential Integrity on Employee
CREATE OR REPLACE FUNCTION public.fn_prevent_employee_soft_delete()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_sales_cnt bigint := 0;
  v_jh_cnt bigint := 0;
  v_user_cnt bigint := 0;
  v_total bigint := 0;
BEGIN
  IF NEW.is_deleted = true AND (OLD.is_deleted = false OR OLD.is_deleted IS NULL) THEN
    SELECT COUNT(*) INTO v_sales_cnt FROM public.sales WHERE empno = NEW.empno AND is_deleted = false;
    SELECT COUNT(*) INTO v_jh_cnt FROM public.jobhistory WHERE empno = NEW.empno AND is_deleted = false;
    SELECT COUNT(*) INTO v_user_cnt FROM public.app_user WHERE empno = NEW.empno AND blocked = false;

    v_total := v_sales_cnt + v_jh_cnt + v_user_cnt;
    IF v_total > 0 THEN
      RAISE EXCEPTION 'Cannot soft-delete employee %: % active child record(s) reference this employee (% sales, % job history, % linked users).',
        NEW.empno, v_total, v_sales_cnt, v_jh_cnt, v_user_cnt
        USING ERRCODE = '23503';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_prevent_employee_soft_delete
BEFORE UPDATE OF is_deleted ON public.employee
FOR EACH ROW EXECUTE FUNCTION public.fn_prevent_employee_soft_delete();

-- 5. Triggers Enforcing Soft-Delete Referential Integrity on Department
CREATE OR REPLACE FUNCTION public.fn_prevent_department_soft_delete()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_cnt bigint := 0;
BEGIN
  IF NEW.is_deleted = true AND (OLD.is_deleted = false OR OLD.is_deleted IS NULL) THEN
    SELECT COUNT(*) INTO v_cnt FROM public.jobhistory WHERE deptcode = NEW.deptcode AND is_deleted = false;
    IF v_cnt > 0 THEN
      RAISE EXCEPTION 'Cannot soft-delete department %: % active employee job history record(s) reference this department.',
        NEW.deptcode, v_cnt
        USING ERRCODE = '23503';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_prevent_department_soft_delete
BEFORE UPDATE OF is_deleted ON public.department
FOR EACH ROW EXECUTE FUNCTION public.fn_prevent_department_soft_delete();

-- 6. Triggers Enforcing Soft-Delete Referential Integrity on Job
CREATE OR REPLACE FUNCTION public.fn_prevent_job_soft_delete()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_cnt bigint := 0;
BEGIN
  IF NEW.is_deleted = true AND (OLD.is_deleted = false OR OLD.is_deleted IS NULL) THEN
    SELECT COUNT(*) INTO v_cnt FROM public.jobhistory WHERE jobcode = NEW.jobcode AND is_deleted = false;
    IF v_cnt > 0 THEN
      RAISE EXCEPTION 'Cannot soft-delete job %: % active employee career assignment(s) reference this job.',
        NEW.jobcode, v_cnt
        USING ERRCODE = '23503';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_prevent_job_soft_delete
BEFORE UPDATE OF is_deleted ON public.job
FOR EACH ROW EXECUTE FUNCTION public.fn_prevent_job_soft_delete();
