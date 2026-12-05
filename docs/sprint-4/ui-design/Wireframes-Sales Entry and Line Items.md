# Hope ERP Sales Entry & Line Items Wireframes

## Task information

| Item | Details |
| ----- | ----- |
| **Task ID** | S4-UIX-01 |
| **Task name** | Wireframes: sales entry and line items |
| **Role** | UI/UX Designer |
| **Assignee** | Phil Emmanuel Hitalia |

## UX Strategy & Architecture

These wireframes define the **Sales Orders & Line Items Sub-Ledger** interface for the Hope ERP system. Operating as the core commercial transaction workflow, the design separates transaction headers from effective-dated product line items while enforcing strict referential integrity and granular permission checks:

* **Two-Step Transaction Entry:** Sales headers (`Trans No`, `Sales Date`, `Customer`, `Salesperson`) are created first via `New Sale`, followed by adding individual product line items inside the `Sale Details` sub-ledger modal.
* **Effective-Dated Price Resolution:** Unit prices on line items are read-only and automatically derived from the product's price history as of the transaction's `Sales Date` (`auto-filled`), preventing manual price tampering.
* **Segregated Permissions & Audit Provenance:** Header rights (`Sale - Add/Edit/Delete`) and line-item rights (`Sale Detail - Add/Edit/Delete`) are enforced independently, with every record displaying `CREATED`, `EDITED`, and `DELETED` provenance stamps.
* **Two-Tier Defensive Deletion:** Attempting to delete a sale with active line items or payment receipts triggers a `BlockedDeleteModal` (`Referential Integrity Guard`); unreferenced sales display a reversible `ConfirmDeleteModal`.

---

## 1. Sales Orders Main Screen

![alt text](01_sales_list_wireframe.png)

### Layout and components
* **Header & Context:** Displays the `OPERATIONS / COMMERCIAL SALES` breadcrumb above `"Sales Orders"` (*"Sales transactions, effective-dated line items, payment receipts, and balance tracking."*) and a `04 SALES ORDERS` counter badge.
* **Toolbar Controls:** Segmented status tabs (`Active (3)`, `Inactive (1)`, `All (4)`), real-time search (`Search trans no, customer...`), and primary `+ New Sale` button.
* **Master Data Table:**
  * **Columns:** `TRANS NO`, `SALES DATE`, `CUSTOMER`, `SALESPERSON`, `TOTAL AMOUNT`, `STATUS`, `PROVENANCE STAMP`, and `ACTIONS`.
  * **Live Payment Status Indicators:** Under `TOTAL AMOUNT`, rows surface payment state (`● Bal: $100.00`, `● Paid in full`, `● Unpaid`).
  * **Row Actions:** Active orders show `Details`, `Payments`, and `Delete`; soft-deleted orders (`T-004`) swap `Delete` for `Restore`.

---

## 2. New Sale Header Modal

![alt text](02_new_sale_header_modal_wireframe.png)

### Layout and components
* **Modal Header:** `New Sale Header` (*"Create a sales transaction header · Line items added next"*).
* **Form Structure:** Auto-generated disabled `Transaction No.` (`T-005`), `Sales Date` picker (`2026-12-01`) governing price-as-of-date lookups, `Customer` dropdown (`C-001 — Acme Corporation (Net 30)`), `Salesperson` dropdown (`E-002 — Juan Reyes`), and read-only `Audit Provenance Preview`.
* **Modal Actions:** `Cancel` and `Create Sale Header`.

---

## 3. Sale Details Modal (Line Items Sub-Ledger)

![alt text](03_sale_details_line_items_modal_wireframe.png)

### Layout and components
* **Modal Header:** `Sale Details — T-001` (*"Acme Corporation · Sales Date: 2026-10-01 · Salesperson: Juan Reyes"*).
* **Summary Strip:** `.detail-total-strip` displaying `2 active lines · Prices resolved as of 2026-10-01` alongside `Total: $234.50`.
* **Toolbar & Table:** `Active (2)` / `Inactive (0)` / `All (2)` filter tabs, `+ Add Line Item` CTA, and table columns (`PROD CODE`, `PRODUCT`, `QTY`, `UNIT PRICE`, `LINE TOTAL`, `STATUS`, `STAMP`, `ACTIONS`).

---

## 4. Add / Edit Line Item Modal

![alt text](04_add_edit_line_item_modal_wireframe.png)

### Layout and components
* **Modal Header:** `Add Line Item — T-001` (*"Unit price is resolved from price history as of 2026-10-01"*).
* **Form Controls:** `Product` dropdown (`P-003 — Lubricant Oil 5L (can)`), read-only `Unit Price` (`$28.00 · auto-filled`), numeric `Quantity` input (`5`, requiring positive integer `> 0`), and highlighted `Calculated Line Total` strip (`$140.00`).
* **Modal Actions:** `Cancel` and `Save Line Item`.

---

## 5. Sales Soft-Delete & Referential Integrity Guard Flows

![alt text](05_sale_delete_flows_wireframe.png)

### Layout and components
* **Left — Soft-Delete Confirmation (`Deactivate Sales Order T-003?`):** Amber warning callout explaining that the transaction is marked `Inactive` and hidden from standard views while remaining restorable by Admins/Superadmins.
* **Right — Blocked Delete Modal (`Referential Integrity Guard`):** Red alert callout blocking deletion of `T-001` because active line items and payment receipts (`OR-1001`, `OR-1002`) reference the order.

---

## 6. Sales Empty State / Zero Search Results

![alt text](06_sales_empty_state_wireframe.png)

### Layout and components
* **Context Preservation:** Keeps the `Sales Orders` header, `All (4)` filter, and search query (`T-999`) intact while updating the counter to `00 MATCHES`.
* **Zero-State Card:** Displays `"No sales orders matching 'T-999'"` with `Clear Search` and `+ New Sale` recovery actions.

---
