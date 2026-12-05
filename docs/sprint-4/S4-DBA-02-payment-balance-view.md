# [S4-DBA-02] Payment Balance View (Per Transaction and Customer)

## Sprint Task Reference
- **Task ID:** S4-DBA-02
- **Sprint:** Sprint 4 (Weeks 7-8)
- **Role:** DB Admin
- **Author:** Joe Andre Roja
- **Closes Issue:** Closes #263

---

## 1. Executive Summary

To power accounts receivable tracking in the Payments & Balances workflow (`BalancesPage.tsx`, `RecordPaymentModal.tsx`), this migration builds on `v_sales_totals` (`S4-DBA-01`) to provide:
1. **Transaction Payment Balance (`v_transaction_payment_balance` & `get_transaction_balance`)**: Calculates `total_amount`, `total_paid` (from active `payment` rows), `remaining_balance`, `payment_count`, and `payment_status` (`PAID`, `PARTIAL`, `UNPAID`).
2. **Customer Payment Balance (`v_customer_payment_balance` & `get_customer_balance`)**: Aggregates transaction totals and payments per customer to expose `total_billed`, `total_paid`, `open_balance`, and `balance_status` (`Settled`, `Outstanding`).

---

## 2. Database Objects Provisioned

| Object Name | Type | Purpose |
| :--- | :--- | :--- |
| `public.v_transaction_payment_balance` | View | Per-transaction billed amount, paid total, remaining balance, and status |
| `public.v_customer_payment_balance` | View | Per-customer aggregated billed, paid, open balance, and status |
| `public.get_transaction_balance(p_transno)` | SQL Function | Parameterized balance lookup for a specific transaction |
| `public.get_customer_balance(p_custno)` | SQL Function | Parameterized balance lookup for all or a specific customer |

---

## 3. Live Verification Samples

### 3.1 Transaction Balance (`v_transaction_payment_balance`)
```sql
SELECT transno, custno, total_amount, total_paid, remaining_balance, payment_count, payment_status
FROM public.v_transaction_payment_balance
ORDER BY total_amount DESC
LIMIT 5;
```

```text
 transno  | custno | total_amount | total_paid | remaining_balance | payment_count | payment_status
----------+--------+--------------+------------+-------------------+---------------+----------------
 TR000120 | C0078  |    103708.17 |  103708.17 |              0.00 |             3 | PAID
 TR000119 | C0077  |     77494.40 |   77494.40 |              0.00 |             3 | PAID
 TR000123 | C0081  |     41898.90 |   41898.90 |              0.00 |             2 | PAID
 TR000122 | C0080  |     27587.77 |   27587.77 |              0.00 |             1 | PAID
 TR000073 | C0046  |     23200.22 |   23200.22 |              0.00 |             2 | PAID
```

### 3.2 Customer Balance (`get_customer_balance`)
```sql
SELECT custno, custname, transaction_count, total_billed, total_paid, open_balance, balance_status
FROM public.get_customer_balance(NULL)
LIMIT 5;
```

```text
 custno |     custname      | transaction_count | total_billed | total_paid | open_balance | balance_status
--------+-------------------+-------------------+--------------+------------+--------------+----------------
 C0035  | Gravity Media     |                 2 |     13556.36 |    8709.16 |      4847.20 | Outstanding
 C0011  | B&G Foods         |                 3 |     15412.87 |   11267.77 |      4145.10 | Outstanding
 C0033  | Quantum Networks  |                 2 |      9688.85 |    6314.99 |      3373.86 | Outstanding
 C0004  | HMS Holdings, Inc |                 2 |      7093.04 |    5093.40 |      1999.64 | Outstanding
 C0052  | Lowell High School|                 2 |      8077.47 |    6287.00 |      1790.47 | Outstanding
```
