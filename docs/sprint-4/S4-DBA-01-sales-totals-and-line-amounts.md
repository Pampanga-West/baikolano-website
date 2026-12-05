# [S4-DBA-01] Query: Sales Totals and Line Amounts

## Sprint Task Reference
- **Task ID:** S4-DBA-01
- **Sprint:** Sprint 4 (Weeks 7-8)
- **Role:** DB Admin
- **Author:** Joe Andre Roja
- **Closes Issue:** Closes #261

---

## 1. Executive Summary

To support accurate financial calculations across the Sales module (`SalesPage.tsx`, `SaleDetailModal.tsx`) and downstream balance/reporting views, this migration provisions server-side PostgreSQL views, functions, and partial indexes that compute:
1. **Line-Level Amounts (`v_sales_line_amounts`)**: Dynamically resolves each item's `unit_price` from `pricehist` as of the parent sale's `salesdate` via `public.get_price_as_of_date(prodcode, salesdate)` (with fallback to the latest active price) and calculates `line_amount = ROUND(quantity * unit_price, 2)`.
2. **Transaction Totals (`v_sales_totals` & `get_sale_totals`)**: Aggregates active line items (`is_deleted = false`) per transaction to return `line_count`, `total_quantity`, and `total_amount` alongside customer and salesperson details.
3. **Partial Indexes**: Accelerates date-ordered sales listings, customer/salesperson joins, and line/payment lookups.

---

## 2. Database Objects Provisioned

| Object Name | Type | Purpose |
| :--- | :--- | :--- |
| `idx_sales_salesdate_desc` | Partial Index | Fast sorting on `sales(salesdate DESC) WHERE is_deleted = false` |
| `idx_sales_custno` | Partial Index | Fast customer join on `sales(custno) WHERE is_deleted = false` |
| `idx_sales_empno` | Partial Index | Fast salesperson join on `sales(empno) WHERE is_deleted = false` |
| `idx_salesdetail_transno` | Partial Index | Fast line-item lookup per transaction |
| `idx_salesdetail_prodcode` | Partial Index | Fast product aggregation across sales lines |
| `idx_payment_transno` | Partial Index | Fast payment lookup per transaction |
| `public.v_sales_line_amounts` | View | Line-level quantity, resolved `unit_price`, and `line_amount` |
| `public.v_sales_totals` | View | Header-level `line_count`, `total_quantity`, and `total_amount` |
| `public.get_sale_totals(p_transno)` | SQL Function | Parameterized lookup for all or specific transactions |

---

## 3. Live Verification Samples

### 3.1 Line Amounts (`v_sales_line_amounts`)
```sql
SELECT transno, prodcode, quantity, unit_price, line_amount
FROM public.v_sales_line_amounts
WHERE is_deleted = false
ORDER BY transno DESC
LIMIT 5;
```

```text
 transno  | prodcode | quantity | unit_price | line_amount
----------+----------+----------+------------+-------------
 TR000124 | AM0002   |    10.00 |      72.72 |      727.20
 TR000124 | MD0006   |     5.00 |     136.72 |      683.60
 TR000124 | NB0005   |     3.00 |    1184.72 |     3554.16
 TR000124 | PC0002   |    15.00 |     197.99 |     2969.85
 TR000124 | PF0005   |     3.00 |     108.18 |      324.54
```

### 3.2 Transaction Totals (`get_sale_totals`)
```sql
SELECT transno, salesdate, custno, custname, salesperson_name, line_count, total_quantity, total_amount
FROM public.get_sale_totals(NULL)
WHERE is_deleted = false
LIMIT 5;
```

```text
 transno | salesdate  | custno |      custname       | salesperson_name | line_count | total_quantity | total_amount
---------+------------+--------+---------------------+------------------+------------+----------------+--------------
 T-088   | 2026-11-28 | C-001  | Acme Corporation    | Juan Reyes       |          0 |              0 |         0.00
 T-103   | 2026-11-20 | C-001  | Acme Corporation    | John Smith       |          0 |              0 |         0.00
 T-102   | 2026-11-20 | C-001  | Acme Corporation    | John Smith       |          0 |              0 |         0.00
 T-100   | 2026-11-01 | C0001  | Globus Medical, Inc | John Smith       |          2 |           7.00 |       429.98
 T-099   | 2026-11-01 | C0001  | Globus Medical, Inc | John Smith       |          2 |           7.00 |       429.98
```
