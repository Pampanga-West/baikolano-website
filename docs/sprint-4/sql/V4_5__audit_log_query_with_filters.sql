-- ==============================================================================
-- Migration: V4_5__audit_log_query_with_filters.sql
-- Sprint 4 Task: [S4-DBA-05] Audit log query with filters
-- Author: Joe Andre Roja (DB Admin)
-- Description:
--   Creates B-Tree and GIN trigram indexes on audit_log, a normalized view
--   (v_audit_log_entries), and a parameterized PL/pgSQL query function
--   (query_audit_logs) supporting multi-criteria filtering and pagination.
-- ==============================================================================

-- 1. Performance Indexes on public.audit_log
CREATE INDEX IF NOT EXISTS idx_audit_log_action_at_desc
  ON public.audit_log (action_at DESC);

CREATE INDEX IF NOT EXISTS idx_audit_log_table_action_at
  ON public.audit_log (table_name, action_at DESC);

CREATE INDEX IF NOT EXISTS idx_audit_log_action
  ON public.audit_log (action);

CREATE INDEX IF NOT EXISTS idx_audit_log_action_by_trgm
  ON public.audit_log USING gin (action_by gin_trgm_ops);

CREATE INDEX IF NOT EXISTS idx_audit_log_record_key_trgm
  ON public.audit_log USING gin (record_key gin_trgm_ops);

-- 2. View: Audit Log Entries ordered chronologically (newest first)
CREATE OR REPLACE VIEW public.v_audit_log_entries AS
SELECT
  al.audit_id,
  al.table_name,
  al.action,
  al.record_key,
  al.old_values,
  al.new_values,
  al.action_by,
  al.action_at
FROM public.audit_log al
ORDER BY al.action_at DESC, al.audit_id DESC;

-- 3. Parameterized Function: Query audit logs with multi-criteria filters & pagination
CREATE OR REPLACE FUNCTION public.query_audit_logs(
  p_table_name character varying DEFAULT NULL,
  p_action character varying DEFAULT NULL,
  p_action_by character varying DEFAULT NULL,
  p_record_key character varying DEFAULT NULL,
  p_from_date date DEFAULT NULL,
  p_to_date date DEFAULT NULL,
  p_search text DEFAULT NULL,
  p_limit integer DEFAULT 100,
  p_offset integer DEFAULT 0
)
RETURNS TABLE (
  audit_id bigint,
  table_name character varying,
  action character varying,
  record_key character varying,
  old_values jsonb,
  new_values jsonb,
  action_by character varying,
  action_at timestamp with time zone,
  total_count bigint
)
LANGUAGE plpgsql
STABLE
AS $function$
BEGIN
  IF p_from_date IS NOT NULL AND p_to_date IS NOT NULL AND p_from_date > p_to_date THEN
    RAISE EXCEPTION 'From Date (%) cannot be later than To Date (%).', p_from_date, p_to_date;
  END IF;

  RETURN QUERY
  SELECT
    al.audit_id,
    al.table_name,
    al.action,
    al.record_key,
    al.old_values,
    al.new_values,
    al.action_by,
    al.action_at,
    COUNT(*) OVER () AS total_count
  FROM public.audit_log al
  WHERE (p_table_name IS NULL OR UPPER(TRIM(p_table_name)) = 'ALL' OR LOWER(al.table_name) = LOWER(TRIM(p_table_name)))
    AND (p_action IS NULL OR UPPER(TRIM(p_action)) = 'ALL' OR UPPER(al.action) = UPPER(TRIM(p_action)))
    AND (p_action_by IS NULL OR TRIM(p_action_by) = '' OR al.action_by ILIKE '%' || TRIM(p_action_by) || '%')
    AND (p_record_key IS NULL OR TRIM(p_record_key) = '' OR al.record_key ILIKE '%' || TRIM(p_record_key) || '%')
    AND (p_from_date IS NULL OR al.action_at::date >= p_from_date)
    AND (p_to_date IS NULL OR al.action_at::date <= p_to_date)
    AND (
      p_search IS NULL
      OR TRIM(p_search) = ''
      OR al.table_name ILIKE '%' || TRIM(p_search) || '%'
      OR al.action ILIKE '%' || TRIM(p_search) || '%'
      OR al.record_key ILIKE '%' || TRIM(p_search) || '%'
      OR al.action_by ILIKE '%' || TRIM(p_search) || '%'
      OR COALESCE(al.old_values::text, '') ILIKE '%' || TRIM(p_search) || '%'
      OR COALESCE(al.new_values::text, '') ILIKE '%' || TRIM(p_search) || '%'
    )
  ORDER BY al.action_at DESC, al.audit_id DESC
  LIMIT GREATEST(1, LEAST(500, COALESCE(p_limit, 100)))
  OFFSET GREATEST(0, COALESCE(p_offset, 0));
END;
$function$;

-- 4. Refresh optimizer statistics
ANALYZE public.audit_log;
