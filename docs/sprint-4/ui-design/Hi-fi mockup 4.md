# Hope ERP Sales, Payments, Reports & Audit Log (High-Fidelity)

## Task information

| Item | Details |
| ----- | ----- |
| **Task ID** | S4-UIX-04 |
| **Task name** | Hi-fi mockups and handoff notes |
| **Role** | UI/UX Designer |
| **Assignee** | Phil Emmanuel Hitalia |

## UX Strategy & User Flow Context

These high-fidelity mockups finalize the **Sprint 4 Commercial Operations, Decision Support, and Governance** interfaces using the Hope Inc. ERP design system (`#0f172a` midnight navy sidebar, `#f8fafc` content canvas, `#2563eb` primary royal blue accents, and `Manrope` / `DM Sans` typography):

* **End-to-End Order-to-Cash Flow:** Connects `Sales Orders` headers, `Sale Details` effective-dated line items, `Payments & Balance` official receipts, and `Customer Balance Summary` receivables into a unified modal-driven workspace.
* **Per-Report Rights & Print/PDF Output:** The `Reports` module surfaces 7 operational reports with a `#2563eb` active tab bar (paired with `#3b82f6` / `#0f172a` in Dark Mode), date-range & `Top N` filters, and clean `@media print` / `Save as PDF` formatting.
* **Superadmin Audit Integrity:** `Audit Log` enforces Superadmin-only access (`403` for non-Superadmins) and opens interactive diff modals comparing `old_values` vs. `new_values`.

---

## 1. Sales Orders Main Screen

![alt text](01_sales_list_hifi.png)

### Layout and components
* **Header & Controls:** `COMMERCIAL OPERATIONS` kicker, `"Sales Orders"` heading, `04 TRANSACTIONS` counter, `Active (3)` / `Inactive (1)` / `All (4)` tabs, search input, and `+ New Sale` primary CTA.
* **Data Grid:** Displays `TRANS NO`, `SALES DATE`, `CUSTOMER`, `SALESPERSON`, `TOTAL AMOUNT` with live balance indicators (`● Bal: $100.00`, `● Paid in full`, `● Unpaid`), `STATUS`, `STAMP`, and `Details` / `Payments` / `Delete` (or `Restore`) actions.

---

## 2. New Sale Header Modal

![alt text](02_new_sale_header_modal_hifi.png)

### Layout and components
* **Modal Header & Form:** `New Sale Header` with auto-numbered `Trans No` (`T-005`), `Sales Date` picker (`2026-12-01`), `Customer` dropdown, and `Salesperson` dropdown.

---

## 3. Sale Details Modal

![alt text](03_sale_details_modal_hifi.png)

### Layout and components
* **Summary Banner & Table:** Soft blue total strip (`2 active lines · Effective-date pricing active` | `Total: $234.50`), status filters, `+ Add Line Item` CTA, and line-item table with `Edit` / `Delete` actions.

---

## 4. Add Line Item Modal

![alt text](04_add_line_item_modal_hifi.png)

### Layout and components
* **Auto-Filled Price & Total:** `Product` selector, read-only `Unit Price` (`$28.00 · auto-filled`), positive integer `Quantity` input (`5`), and soft blue `Calculated Line Total` banner (`$140.00`).

---

## 5. Payments & Balance Modal (Payment History)

![alt text](05_payments_history_hifi.png)

### Layout and components
* **Balance Strip & OR Table:** 3-column `.balance-strip-hifi` (`$234.50` / `$134.50` / `$100.00`), `+ Record Payment` button, and Official Receipt table (`OR-1001`, `OR-1002`) with `Void` actions.

---

## 6. Record Payment Modal

![alt text](06_record_payment_modal_hifi.png)

### Layout and components
* **Form Controls:** Auto-filled `OR No.` (`OR-1004`), `Pay Date` (`2026-12-01`), and `Amount` pre-filled with remaining balance (`100.00`) under overpayment guard validation.

---

## 7. Customer Balance Summary Tab

![alt text](07_customer_balance_summary_hifi.png)

### Layout and components
* **Accounts Receivable Overview:** KPI strip (`Total Billed: $884.50`, `Total Collected: $274.50`, `Total Outstanding: $610.00`), `All / Owing / Settled` filters, search box, `Current Sale Customer` pill, and `Outstanding` / `Settled` badges.

---

## 8. Paid In Full State

![alt text](08_paid_in_full_state_hifi.png)

### Layout and components
* **Settled Indicator:** `Remaining Balance` shows `$0.00` with emerald `✓ Paid in full` badge.

---

## 9. Sales Defensive Deletion Flows

![alt text](09_sales_delete_flows_hifi.png)

### Layout and components
* **Dual-Panel Specification:** Left amber `ConfirmDeleteModal` (`Deactivate Sales Order T-003?`) vs. right red `BlockedDeleteModal` (`Referential Integrity Guard` blocking `T-001` due to active line items and receipts).

---

## 10. Sales Empty State

![alt text](10_sales_empty_state_hifi.png)

### Layout and components
* **Zero-Match State:** Preserves `Sales Orders` header, filter tabs, and search query (`T-999`) with `Clear Search` recovery CTA.

---

## 11. Reports & Print / Save as PDF View

![alt text](11_reports_and_audit_viewer_hifi.png)

### Layout and components
* **7-Report Tab Bar:** Displays `01 Top Customers` through `07 Top Sales` with `#2563eb` blue active tab styling, `7 OF 7 REPORTS ASSIGNED` badge, `Print` and `Save as PDF` buttons, and formatted report table.

---
