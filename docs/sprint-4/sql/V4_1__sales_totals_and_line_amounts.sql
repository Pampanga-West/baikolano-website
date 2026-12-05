-- ==============================================================================
-- Migration: V4_1__sales_totals_and_line_amounts.sql
-- Sprint 4 Task: [S4-DBA-01] Query: sales totals and line amounts
-- Author: Joe Andre Roja (DB Admin)
-- Description:
--   Creates performance indexes, database views, and parameterized functions for
--   computing sales line amounts (resolving unit price from pricehist as of
--   salesdate) and aggregated sales transaction totals.
-- ==============================================================================

-- 1. Performance indexes for Sales, SalesDetail, and Payment lookups
CREATE INDEX IF NOT EXISTS idx_sales_salesdate_desc
  ON public.sales (salesdate DESC)
  WHERE (is_deleted = false);

CREATE INDEX IF NOT EXISTS idx_sales_custno
  ON public.sales (custno)
  WHERE (is_deleted = false);

CREATE INDEX IF NOT EXISTS idx_sales_empno
  ON public.sales (empno)
  WHERE (is_deleted = false);

CREATE INDEX IF NOT EXISTS idx_salesdetail_transno
  ON public.salesdetail (transno)
  WHERE (is_deleted = false);

CREATE INDEX IF NOT EXISTS idx_salesdetail_prodcode
  ON public.salesdetail (prodcode)
  WHERE (is_deleted = false);

CREATE INDEX IF NOT EXISTS idx_payment_transno
  ON public.payment (transno)
  WHERE (is_deleted = false);

-- 2. View: Line-level sales amounts with unit price resolved as of salesdate
CREATE OR REPLACE VIEW public.v_sales_line_amounts AS
SELECT
  sd.transno,
  s.salesdate,
  s.custno,
  s.empno,
  sd.prodcode,
  p.description AS product_description,
  p.unit,
  sd.quantity,
  COALESCE(
    public.get_price_as_of_date(sd.prodcode, s.salesdate),
    (
      SELECT ph.unitprice
      FROM public.pricehist ph
      WHERE ph.prodcode = sd.prodcode
        AND ph.is_deleted = false
      ORDER BY ph.effdate DESC
      LIMIT 1
    ),
    0::numeric
  ) AS unit_price,
  ROUND(
    (
      sd.quantity * COALESCE(
        public.get_price_as_of_date(sd.prodcode, s.salesdate),
        (
          SELECT ph.unitprice
          FROM public.pricehist ph
          WHERE ph.prodcode = sd.prodcode
            AND ph.is_deleted = false
          ORDER BY ph.effdate DESC
          LIMIT 1
        ),
        0::numeric
      )
    )::numeric,
    2
  ) AS line_amount,
  sd.is_deleted,
  sd.stamp
FROM public.salesdetail sd
JOIN public.sales s
  ON s.transno = sd.transno
LEFT JOIN public.product p
  ON p.prodcode = sd.prodcode;

-- 3. View: Aggregated sales transaction totals
CREATE OR REPLACE VIEW public.v_sales_totals AS
SELECT
  s.transno,
  s.salesdate,
  s.custno,
  c.custname,
  s.empno,
  TRIM(COALESCE(e.firstname, '') || ' ' || COALESCE(e.lastname, '')) AS salesperson_name,
  COUNT(la.prodcode) FILTER (WHERE la.is_deleted = false) AS line_count,
  COALESCE(SUM(la.quantity) FILTER (WHERE la.is_deleted = false), 0::numeric) AS total_quantity,
  COALESCE(SUM(la.line_amount) FILTER (WHERE la.is_deleted = false), 0::numeric(14,2)) AS total_amount,
  s.is_deleted,
  s.stamp
FROM public.sales s
LEFT JOIN public.customer c
  ON c.custno = s.custno
LEFT JOIN public.employee e
  ON e.empno = s.empno
LEFT JOIN public.v_sales_line_amounts la
  ON la.transno = s.transno
GROUP BY
  s.transno,
  s.salesdate,
  s.custno,
  c.custname,
  s.empno,
  e.firstname,
  e.lastname,
  s.is_deleted,
  s.stamp;

-- 4. Parameterized Function: Get sale totals (all or filtered by transno)
CREATE OR REPLACE FUNCTION public.get_sale_totals(p_transno character varying DEFAULT NULL)
RETURNS TABLE (
  transno character varying,
  salesdate date,
  custno character varying,
  custname character varying,
  empno character varying,
  salesperson_name text,
  line_count bigint,
  total_quantity numeric,
  total_amount numeric,
  is_deleted boolean
)
LANGUAGE sql
STABLE
AS $function$
  SELECT
    v.transno,
    v.salesdate,
    v.custno,
    v.custname,
    v.empno,
    v.salesperson_name,
    v.line_count,
    v.total_quantity,
    v.total_amount,
    v.is_deleted
  FROM public.v_sales_totals v
  WHERE (p_transno IS NULL OR UPPER(TRIM(v.transno)) = UPPER(TRIM(p_transno)))
  ORDER BY v.salesdate DESC, v.transno DESC;
$function$;

-- 5. Refresh optimizer statistics
ANALYZE public.sales;
ANALYZE public.salesdetail;
ANALYZE public.payment;
