# [S4-DBA-04] Report Queries, Part 2: Top Customers, Top Products, Top Sales (Date Range, Top N)

## Sprint Task Reference
- **Task ID:** S4-DBA-04
- **Sprint:** Sprint 4 (Weeks 7-8)
- **Role:** DB Admin
- **Author:** Joe Andre Roja
- **Closes Issue:** Closes #267

---

## 1. Executive Summary

To power the analytical ranking reports in `ReportsPage.tsx` (`S4-DEV-05`), this migration provisions parameterized PL/pgSQL functions (supporting optional `p_from_date`, `p_to_date`, and `p_top_n` filters, with built-in date-range validation) and default Top 25 views:
1. **Top Customers by Sales (`get_report_top_customers` & `v_report_top_customers`)**: Ranks active customers by aggregated active sales total within the date range.
2. **Top Products by Sales Amount (`get_report_top_products` & `v_report_top_products`)**: Aggregates `qty_sold` and `sales_amount` across active sales lines within the date range.
3. **Top Sales Transactions (`get_report_top_sales` & `v_report_top_sales`)**: Ranks highest-value active sales transactions with customer and salesperson details.

---

## 2. Database Objects Provisioned

| Object Name | Type | Parameters | Purpose |
| :--- | :--- | :--- | :--- |
| `public.get_report_top_customers` | PL/pgSQL Function | `p_from_date`, `p_to_date`, `p_top_n` | Ranked customers by sales total |
| `public.get_report_top_products` | PL/pgSQL Function | `p_from_date`, `p_to_date`, `p_top_n` | Ranked products by sales amount & qty |
| `public.get_report_top_sales` | PL/pgSQL Function | `p_from_date`, `p_to_date`, `p_top_n` | Ranked sales transactions by total |
| `public.v_report_top_customers` | View | — | Default all-time Top 25 customers |
| `public.v_report_top_products` | View | — | Default all-time Top 25 products |
| `public.v_report_top_sales` | View | — | Default all-time Top 25 sales |

---

## 3. Live Verification Samples

### 3.1 Top Customers (`get_report_top_customers`)
```sql
SELECT * FROM public.get_report_top_customers(NULL, NULL, 5);
```

```text
 rank | custno |      custname      | transaction_count | total_sales
------+--------+--------------------+-------------------+-------------
    1 | C0078  | FDA New York       |                 1 |   103708.17
    2 | C0077  | Office NY Tech Serv|                 1 |    77494.40
    3 | C0081  | Acme Supplies Inc  |                 1 |    41898.90
    4 | C0080  | Social Sec Admn CA |                 1 |    27587.77
    5 | C0046  | Oxford Academy     |                 1 |    23200.22
```

### 3.2 Top Products (`get_report_top_products`)
```sql
SELECT * FROM public.get_report_top_products(NULL, NULL, 5);
```

```text
 rank | prodcode |     description      | unit | qty_sold | sales_amount
------+----------+----------------------+------+----------+--------------
    1 | PC0004   | Dell Inspiron 660    | ea   |   444.00 |    238872.00
    2 | NB0005   | Apple Mac Pro Laptop | ea   |   116.00 |    137427.52
    3 | PS0001   | VirServ 12Core 128GB | pc   |    19.00 |     60800.00
    4 | PC0002   | Dell 745 Opti Desk   | ea   |   149.00 |     29320.51
    5 | PC0003   | Dell Inspiron Desk   | ea   |    54.00 |     21060.00
```

### 3.3 Top Sales (`get_report_top_sales`)
```sql
SELECT * FROM public.get_report_top_sales(NULL, NULL, 5);
```

```text
 rank | transno  | salesdate  | custno |      custname       | empno |  salesperson_name  | total_amount
------+----------+------------+--------+---------------------+-------+--------------------+--------------
    1 | TR000120 | 2011-04-10 | C0078  | FDA New York        | 00055 | Ursula Travis      |    103708.17
    2 | TR000119 | 2011-04-10 | C0077  | Office NY Tech Serv | 00063 | Albert Grant       |     77494.40
    3 | TR000123 | 2011-04-12 | C0081  | Acme Supplies Inc   | 00019 | Nehemiah Esperanza |     41898.90
    4 | TR000122 | 2011-04-12 | C0080  | Social Sec Admn CA  | 00025 | Ivy Macapagal      |     27587.77
    5 | TR000073 | 2011-02-01 | C0046  | Oxford Academy      | 00021 | Chelie Manchester  |     23200.22
```
