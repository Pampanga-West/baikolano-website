-- ==============================================================================
-- Migration: V4_4__report_queries_top_sales_analytics.sql
-- Sprint 4 Task: [S4-DBA-04] Report queries, part 2: Top Customers, Top Products,
--                Top Sales (date range, Top N)
-- Author: Joe Andre Roja (DB Admin)
-- Description:
--   Creates parameterized SQL report functions (supporting p_from_date,
--   p_to_date, and p_top_n) and default Top 25 views for:
--     1. Top Customers by Sales
--     2. Top Products by Sales Amount
--     3. Top Sales Transactions
-- ==============================================================================

-- 1. Function: Top Customers by Sales (date range + Top N)
CREATE OR REPLACE FUNCTION public.get_report_top_customers(
  p_from_date date DEFAULT NULL,
  p_to_date date DEFAULT NULL,
  p_top_n integer DEFAULT 25
)
RETURNS TABLE (
  rank bigint,
  custno character varying,
  custname character varying,
  transaction_count bigint,
  total_sales numeric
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
    ROW_NUMBER() OVER (ORDER BY SUM(st.total_amount) DESC, st.custno ASC) AS rank,
    st.custno,
    COALESCE(c.custname, st.custno) AS custname,
    COUNT(st.transno) AS transaction_count,
    COALESCE(SUM(st.total_amount), 0::numeric(14,2)) AS total_sales
  FROM public.v_sales_totals st
  LEFT JOIN public.customer c
    ON c.custno = st.custno
   AND c.is_deleted = false
  WHERE st.is_deleted = false
    AND (p_from_date IS NULL OR st.salesdate >= p_from_date)
    AND (p_to_date IS NULL OR st.salesdate <= p_to_date)
  GROUP BY st.custno, c.custname
  ORDER BY total_sales DESC, st.custno ASC
  LIMIT GREATEST(1, COALESCE(p_top_n, 25));
END;
$function$;

-- 2. Function: Top Products by Sales Amount (date range + Top N)
CREATE OR REPLACE FUNCTION public.get_report_top_products(
  p_from_date date DEFAULT NULL,
  p_to_date date DEFAULT NULL,
  p_top_n integer DEFAULT 25
)
RETURNS TABLE (
  rank bigint,
  prodcode character varying,
  description character varying,
  unit character varying,
  qty_sold numeric,
  sales_amount numeric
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
    ROW_NUMBER() OVER (ORDER BY SUM(la.line_amount) DESC, la.prodcode ASC) AS rank,
    la.prodcode,
    COALESCE(p.description, la.prodcode) AS description,
    p.unit,
    COALESCE(SUM(la.quantity), 0::numeric) AS qty_sold,
    COALESCE(SUM(la.line_amount), 0::numeric(14,2)) AS sales_amount
  FROM public.v_sales_line_amounts la
  JOIN public.sales s
    ON s.transno = la.transno
   AND s.is_deleted = false
  LEFT JOIN public.product p
    ON p.prodcode = la.prodcode
   AND p.is_deleted = false
  WHERE la.is_deleted = false
    AND (p_from_date IS NULL OR la.salesdate >= p_from_date)
    AND (p_to_date IS NULL OR la.salesdate <= p_to_date)
  GROUP BY la.prodcode, p.description, p.unit
  ORDER BY sales_amount DESC, la.prodcode ASC
  LIMIT GREATEST(1, COALESCE(p_top_n, 25));
END;
$function$;

-- 3. Function: Top Sales Transactions (date range + Top N)
CREATE OR REPLACE FUNCTION public.get_report_top_sales(
  p_from_date date DEFAULT NULL,
  p_to_date date DEFAULT NULL,
  p_top_n integer DEFAULT 25
)
RETURNS TABLE (
  rank bigint,
  transno character varying,
  salesdate date,
  custno character varying,
  custname character varying,
  empno character varying,
  salesperson_name text,
  total_amount numeric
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
    ROW_NUMBER() OVER (ORDER BY st.total_amount DESC, st.salesdate DESC, st.transno DESC) AS rank,
    st.transno,
    st.salesdate,
    st.custno,
    st.custname,
    st.empno,
    st.salesperson_name,
    st.total_amount
  FROM public.v_sales_totals st
  WHERE st.is_deleted = false
    AND (p_from_date IS NULL OR st.salesdate >= p_from_date)
    AND (p_to_date IS NULL OR st.salesdate <= p_to_date)
  ORDER BY st.total_amount DESC, st.salesdate DESC, st.transno DESC
  LIMIT GREATEST(1, COALESCE(p_top_n, 25));
END;
$function$;

-- 4. Default All-Time Top 25 Views
CREATE OR REPLACE VIEW public.v_report_top_customers AS
SELECT * FROM public.get_report_top_customers(NULL, NULL, 25);

CREATE OR REPLACE VIEW public.v_report_top_products AS
SELECT * FROM public.get_report_top_products(NULL, NULL, 25);

CREATE OR REPLACE VIEW public.v_report_top_sales AS
SELECT * FROM public.get_report_top_sales(NULL, NULL, 25);
