# [S4-DBA-06] Verify Delete Rules for Sales with Details or Payments

## Sprint Task Reference
- **Task ID:** S4-DBA-06
- **Sprint:** Sprint 4 (Weeks 7-8)
- **Role:** DB Admin
- **Author:** Joe Andre Roja
- **Closes Issue:** Closes #271

---

## 1. Executive Summary

To ensure referential integrity across Sales (`sales`), Line Items (`salesdetail`), and Payments (`payment`), this task verifies and extends the database-level delete protection rules:
1. **Trigger Enforcement Verification**:
   - `sales_bu_check` (`trg_check_children()`): Blocks `UPDATE public.sales SET is_deleted = true` whenever active `salesdetail` or `payment` rows reference `transno`.
   - `sales_bd_block` (`trg_block_hard_delete()`): Blocks all physical `DELETE FROM public.sales` operations.
2. **Pre-Flight Check Function (`public.check_sale_can_delete`)**: Mirrors `check_customer_can_delete` and `check_employee_can_delete` to return `can_delete`, `detail_count`, `payment_count`, `total_child_count`, and a descriptive message.
3. **Audit View (`public.v_sales_delete_guard_audit`)**: Summarizes active child-record counts and `can_delete` status across all sales transactions.

---

## 2. Database Objects Provisioned & Verified

| Object Name | Type | Purpose |
| :--- | :--- | :--- |
| `public.check_sale_can_delete(p_transno)` | PL/pgSQL Function | Pre-flight check returning `detail_count`, `payment_count`, and `can_delete` |
| `public.v_sales_delete_guard_audit` | View | Per-transaction active child counts and delete-eligibility status |
| `sales_bu_check` (`trg_check_children`) | BEFORE UPDATE Trigger | Enforces child-record soft-delete block on `sales` |
| `sales_bd_block` (`trg_block_hard_delete`) | BEFORE DELETE Trigger | Blocks hard deletes on `sales`, `salesdetail`, and `payment` |

---

## 3. Live Verification Results

### 3.1 Protected Sale (`TR000120` — has 6 line items & 3 payments)
```sql
SELECT * FROM public.check_sale_can_delete('TR000120');
```
```text
 can_delete | detail_count | payment_count | total_child_count |                                           message
------------+--------------+---------------+-------------------+---------------------------------------------------------------------------------------------
 f          |            6 |             3 |                 9 | Cannot delete sales transaction TR000120: 6 active line item(s) and 3 active payment(s)...
```

### 3.2 Deletable Sale (`T-088` — 0 line items & 0 payments)
```sql
SELECT * FROM public.check_sale_can_delete('T-088');
```
```text
 can_delete | detail_count | payment_count | total_child_count |                                           message
------------+--------------+---------------+-------------------+---------------------------------------------------------------------------------------------
 t          |            0 |             0 |                 0 | Sales transaction T-088 has no active line items or payments and can be safely soft-deleted.
```

### 3.3 Global Guard Summary (`v_sales_delete_guard_audit`)
```sql
SELECT
  COUNT(*) FILTER (WHERE is_deleted = false AND can_delete = false) AS protected_active_sales,
  COUNT(*) FILTER (WHERE is_deleted = false AND can_delete = true) AS deletable_active_sales,
  COUNT(*) FILTER (WHERE is_deleted = true) AS already_soft_deleted
FROM public.v_sales_delete_guard_audit;
```
```text
 protected_active_sales | deletable_active_sales | already_soft_deleted
------------------------+------------------------+----------------------
                    130 |                      6 |                   10
```
