-- ============================================================================
-- V3_3__link_app_user_empno_to_employee.sql
-- Sprint 3 Deliverable: [S3-DBA-03] Link app_user.empno to employee
-- Author: Joe Andre Roja (DBA)
-- ============================================================================

-- 1. Add empno column to app_user table
ALTER TABLE public.app_user
  ADD COLUMN IF NOT EXISTS empno character varying(10);

-- 2. Add foreign key constraint linking app_user(empno) to employee(empno)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.table_constraints 
    WHERE constraint_name = 'fk_app_user_employee' 
      AND table_name = 'app_user'
  ) THEN
    ALTER TABLE public.app_user
      ADD CONSTRAINT fk_app_user_employee
      FOREIGN KEY (empno) REFERENCES public.employee(empno)
      ON UPDATE CASCADE
      ON DELETE RESTRICT;
  END IF;
END $$;

-- 3. Add index on app_user(empno) for quick lookup
CREATE INDEX IF NOT EXISTS idx_app_user_empno
  ON public.app_user (empno)
  WHERE empno IS NOT NULL;

-- 4. Stored RPC function for atomic user-employee link assignment
CREATE OR REPLACE FUNCTION public.link_user_to_employee(
  p_user_id uuid,
  p_empno character varying
)
RETURNS boolean
LANGUAGE plpgsql
AS $$
BEGIN
  IF p_empno IS NOT NULL AND p_empno <> '' THEN
    IF NOT EXISTS (SELECT 1 FROM public.employee WHERE empno = p_empno) THEN
      RAISE EXCEPTION 'Employee with empno % does not exist.', p_empno
        USING ERRCODE = '23503';
    END IF;
  END IF;

  UPDATE public.app_user
  SET empno = NULLIF(p_empno, ''),
      updated_at = NOW()
  WHERE id = p_user_id;

  RETURN FOUND;
END;
$$;
