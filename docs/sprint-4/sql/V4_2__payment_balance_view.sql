-- ==============================================================================
-- Migration: V4_2__payment_balance_view.sql
-- Sprint 4 Task: [S4-DBA-02] Payment balance view (per transaction and customer)
-- Author: Joe Andre Roja (DB Admin)
-- Description:
--   Provisions database views and parameterized lookup functions for tracking
--   payment balances per transaction and per customer, including PAID/PARTIAL/UNPAID
--   and Settled/Outstanding status indicators.
-- ==============================================================================

-- 1. View: Transaction-level payment balance
CREATE OR REPLACE VIEW public.v_transaction_payment_balance AS
WITH payment_agg AS (
  SELECT
    p.transno,
    COUNT(*) AS payment_count,
    COALESCE(SUM(p.amount), 0::numeric(14,2)) AS total_paid
  FROM public.payment p
  WHERE p.is_deleted = false
  GROUP BY p.transno
)
SELECT
  st.transno,
  st.salesdate,
  st.custno,
  st.custname,
  st.empno,
  st.salesperson_name,
  st.total_amount,
  COALESCE(pa.total_paid, 0::numeric(14,2)) AS total_paid,
  GREATEST(0::numeric(14,2), st.total_amount - COALESCE(pa.total_paid, 0::numeric(14,2))) AS remaining_balance,
  COALESCE(pa.payment_count, 0) AS payment_count,
  CASE
    WHEN st.total_amount > 0 AND (st.total_amount - COALESCE(pa.total_paid, 0::numeric)) <= 0.001 THEN 'PAID'
    WHEN COALESCE(pa.total_paid, 0::numeric) > 0 THEN 'PARTIAL'
    ELSE 'UNPAID'
  END AS payment_status
FROM public.v_sales_totals st
LEFT JOIN payment_agg pa
  ON pa.transno = st.transno
WHERE st.is_deleted = false;

-- 2. View: Customer-level payment balance summary
CREATE OR REPLACE VIEW public.v_customer_payment_balance AS
SELECT
  c.custno,
  c.custname,
  c.payterm,
  COUNT(tb.transno) AS transaction_count,
  COALESCE(SUM(tb.total_amount), 0::numeric(14,2)) AS total_billed,
  COALESCE(SUM(tb.total_paid), 0::numeric(14,2)) AS total_paid,
  GREATEST(0::numeric(14,2), COALESCE(SUM(tb.total_amount), 0::numeric(14,2)) - COALESCE(SUM(tb.total_paid), 0::numeric(14,2))) AS open_balance,
  CASE
    WHEN GREATEST(0::numeric(14,2), COALESCE(SUM(tb.total_amount), 0::numeric(14,2)) - COALESCE(SUM(tb.total_paid), 0::numeric(14,2))) > 0.001 THEN 'Outstanding'
    ELSE 'Settled'
  END AS balance_status
FROM public.customer c
JOIN public.v_transaction_payment_balance tb
  ON tb.custno = c.custno
GROUP BY
  c.custno,
  c.custname,
  c.payterm;

-- 3. Parameterized Function: Transaction balance lookup
CREATE OR REPLACE FUNCTION public.get_transaction_balance(p_transno character varying)
RETURNS TABLE (
  transno character varying,
  salesdate date,
  custno character varying,
  custname character varying,
  total_amount numeric,
  total_paid numeric,
  remaining_balance numeric,
  payment_count bigint,
  payment_status text
)
LANGUAGE sql
STABLE
AS $function$
  SELECT
    v.transno,
    v.salesdate,
    v.custno,
    v.custname,
    v.total_amount,
    v.total_paid,
    v.remaining_balance,
    v.payment_count,
    v.payment_status
  FROM public.v_transaction_payment_balance v
  WHERE UPPER(TRIM(v.transno)) = UPPER(TRIM(p_transno));
$function$;

-- 4. Parameterized Function: Customer balance lookup
CREATE OR REPLACE FUNCTION public.get_customer_balance(p_custno character varying DEFAULT NULL)
RETURNS TABLE (
  custno character varying,
  custname character varying,
  payterm character varying,
  transaction_count bigint,
  total_billed numeric,
  total_paid numeric,
  open_balance numeric,
  balance_status text
)
LANGUAGE sql
STABLE
AS $function$
  SELECT
    v.custno,
    v.custname,
    v.payterm,
    v.transaction_count,
    v.total_billed,
    v.total_paid,
    v.open_balance,
    v.balance_status
  FROM public.v_customer_payment_balance v
  WHERE (p_custno IS NULL OR UPPER(TRIM(v.custno)) = UPPER(TRIM(p_custno)))
  ORDER BY v.open_balance DESC, v.custname ASC;
$function$;
