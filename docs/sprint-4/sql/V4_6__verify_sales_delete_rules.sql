-- ==============================================================================
-- Migration: V4_6__verify_sales_delete_rules.sql
-- Sprint 4 Task: [S4-DBA-06] Verify delete rules for sales with details or payments
-- Author: Joe Andre Roja (DB Admin)
-- Description:
--   Provisions pre-flight delete-guard function check_sale_can_delete(p_transno)
--   and audit view v_sales_delete_guard_audit, complementing the existing
--   sales_bu_check (trg_check_children) and sales_bd_block (trg_block_hard_delete)
--   triggers on public.sales.
-- ==============================================================================

-- 1. Pre-flight Delete Check Function for Sales Transactions
CREATE OR REPLACE FUNCTION public.check_sale_can_delete(p_transno character varying)
RETURNS TABLE (
  can_delete boolean,
  detail_count bigint,
  payment_count bigint,
  total_child_count bigint,
  message text
)
LANGUAGE plpgsql
STABLE
AS $function$
DECLARE
  v_code character varying := UPPER(TRIM(p_transno));
  v_details bigint := 0;
  v_payments bigint := 0;
  v_total bigint := 0;
BEGIN
  SELECT COUNT(*) INTO v_details
  FROM public.salesdetail
  WHERE UPPER(TRIM(transno)) = v_code
    AND is_deleted = false;

  SELECT COUNT(*) INTO v_payments
  FROM public.payment
  WHERE UPPER(TRIM(transno)) = v_code
    AND is_deleted = false;

  v_total := v_details + v_payments;

  IF v_total > 0 THEN
    RETURN QUERY SELECT
      false,
      v_details,
      v_payments,
      v_total,
      format(
        'Cannot delete sales transaction %s: %s active line item(s) and %s active payment(s) reference this record.',
        v_code, v_details, v_payments
      );
  ELSE
    RETURN QUERY SELECT
      true,
      0::bigint,
      0::bigint,
      0::bigint,
      format('Sales transaction %s has no active line items or payments and can be safely soft-deleted.', v_code);
  END IF;
END;
$function$;

-- 2. Audit View: Sales Delete Guard Summary
CREATE OR REPLACE VIEW public.v_sales_delete_guard_audit AS
WITH detail_counts AS (
  SELECT transno, COUNT(*) AS active_detail_count
  FROM public.salesdetail
  WHERE is_deleted = false
  GROUP BY transno
),
payment_counts AS (
  SELECT transno, COUNT(*) AS active_payment_count
  FROM public.payment
  WHERE is_deleted = false
  GROUP BY transno
)
SELECT
  s.transno,
  s.salesdate,
  s.custno,
  s.is_deleted,
  COALESCE(dc.active_detail_count, 0) AS active_detail_count,
  COALESCE(pc.active_payment_count, 0) AS active_payment_count,
  (COALESCE(dc.active_detail_count, 0) + COALESCE(pc.active_payment_count, 0) = 0) AS can_delete
FROM public.sales s
LEFT JOIN detail_counts dc ON dc.transno = s.transno
LEFT JOIN payment_counts pc ON pc.transno = s.transno
ORDER BY s.salesdate DESC, s.transno DESC;
