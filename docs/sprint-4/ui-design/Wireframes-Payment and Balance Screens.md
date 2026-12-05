# Hope ERP Payment & Balance Screens Wireframes

## Task information

| Item | Details |
| ----- | ----- |
| **Task ID** | S4-UIX-02 |
| **Task name** | Wireframes: payment and balance screens |
| **Role** | UI/UX Designer |
| **Assignee** | Phil Emmanuel Hitalia |

## UX Strategy & Architecture

These wireframes define the **Official Receipt Payments & Customer Balance Summary** workflows for the Hope ERP system:

* **Real-Time Balance Strip:** Every payment modal displays a 3-column `.balance-strip` summarizing `Transaction Total`, `Total Paid`, and `Remaining Balance`, recalculating immediately upon recording, voiding, or restoring a receipt.
* **Overpayment Protection:** The `Record Official Receipt` form pre-fills the next sequential `OR No.`, defaults `Payment Date` to today, and validates that payment amounts do not exceed the remaining balance.
* **Dual-Tab Accounts Receivable View:** Switches seamlessly between transaction-level `Payment History` and system-wide `Customer Balance Summary` (`All`, `Owing`, `Settled`) with KPI totals and `Current Sale Customer` highlighting.

---

## 1. Payments & Balance Modal (Payment History Tab)

![alt text](01_payments_balance_modal_wireframe.png)

### Layout and components
* **Modal Header:** `Payments & Balance — T-001` (*"Acme Corporation (C-001) · Sales Date: 2026-10-01"*).
* **Sub-Tabs:** `Payment History (2)` (active) and `Customer Balance Summary`.
* **Balance Strip:** Displays `Transaction Total` (`$234.50`), `Total Paid` (`$134.50` green), and `Remaining Balance` (`$100.00` red).
* **Receipt Table:** `Active (2)` / `Inactive (0)` / `All (2)` filters, `+ Record Payment` button, and columns (`OR NO`, `PAY DATE`, `AMOUNT`, `STATUS`, `PROVENANCE STAMP`, `ACTIONS` with `Void`).

---

## 2. Record Official Receipt Modal (With Overpayment Guard)

![alt text](02_record_payment_modal_wireframe.png)

### Layout and components
* **Modal Header:** `Record Official Receipt — T-001` (*"Remaining balance: $100.00 · Overpayment protection active"*).
* **Form & Validation:** Auto-filled read-only `OR No.` (`OR-1004`), `Payment Date` picker (`2026-12-01`), and `Payment Amount ($)` demonstrating inline error feedback (`"⚠️ Payment amount ($150.00) cannot exceed remaining balance ($100.00)."`) with disabled submit button.

---

## 3. Void Official Receipt Confirmation Modal

![alt text](03_void_restore_payment_modal_wireframe.png)

### Layout and components
* **Modal Header:** `Void Official Receipt OR-1002?` (*"ConfirmDeleteModal · Reversible soft-delete"*).
* **Amber Warning Callout:** Explains that voiding `OR-1002 ($34.50)` marks the receipt `Inactive` and adjusts `T-001`'s open balance from `$100.00` back to `$134.50`, while remaining restorable under `Inactive`.

---

## 4. Customer Balance Summary Tab

![alt text](04_customer_balance_summary_wireframe.png)

### Layout and components
* **KPI Strip:** Displays `Total Billed (All Customers)` (`$884.50`), `Total Collected` (`$274.50`), and `Total Outstanding Receivables` (`$610.00`).
* **Controls & Table:** `All (3)` / `Owing (2)` / `Settled (1)` filter buttons, live search (`Search customer name or code...`), `Current Sale Customer` badge on `C-001 — Acme Corporation`, status badges (`Outstanding`, `Settled`), and filtered footer totals.

---

## 5. Paid In Full Balance State

![alt text](05_paid_in_full_balance_state_wireframe.png)

### Layout and components
* **Settled Strip:** `Remaining Balance` displays `$0.00` paired with a `✓ Paid in full` badge.
* **Action Guard:** `+ Record Payment (Settled)` button is disabled to prevent duplicate payments on settled invoices.

---

## 6. Customer Balance Empty State

![alt text](06_balance_empty_state_wireframe.png)

### Layout and components
* **Zero-Match State:** Displays `"No customer accounts matching 'Wayne Enterprises'"` with a `Clear Search` recovery button while preserving the modal tabs and filter bar.

---
