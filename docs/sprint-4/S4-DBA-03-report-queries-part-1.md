# [S4-DBA-03] Report Queries, Part 1: Product Master List, Active Employees, All Employees, Employee Job History

## Sprint Task Reference
- **Task ID:** S4-DBA-03
- **Sprint:** Sprint 4 (Weeks 7-8)
- **Role:** DB Admin
- **Author:** Joe Andre Roja
- **Closes Issue:** Closes #265

---

## 1. Executive Summary

To power the first four operational reports in `ReportsPage.tsx` (`S4-DEV-04`), this migration provisions dedicated PostgreSQL views and a parameterized function:
1. **Product Master List (`v_report_product_master`)**: Lists all active catalog items (`is_deleted = false`) paired with their current effective unit price as of `CURRENT_DATE`.
2. **Active Employees (`v_report_active_employees`)**: Lists all active, non-separated employees (`is_deleted = false AND sepdate IS NULL`).
3. **All Employees (`v_report_all_employees`)**: Lists the complete non-deleted employment register with `sepdate` and derived `employment_status` (`Active` / `Inactive`).
4. **Employee Job History (`v_report_employee_job_history` & `get_report_employee_job_history`)**: Joins `jobhistory`, `employee`, `job`, and `department` with optional `p_empno` filtering (or `'ALL'`).

---

## 2. Database Objects Provisioned

| Object Name | Type | Purpose |
| :--- | :--- | :--- |
| `public.v_report_product_master` | View | Active products with current effective price |
| `public.v_report_active_employees` | View | Active employees (`sepdate IS NULL`) |
| `public.v_report_all_employees` | View | All non-deleted employees with `Active`/`Inactive` status |
| `public.v_report_employee_job_history` | View | Career and salary history joined with job & department |
| `public.get_report_employee_job_history(p_empno)` | SQL Function | Parameterized job history report with optional employee filter |

---

## 3. Live Verification Samples

### 3.1 Product Master List (`v_report_product_master`)
```sql
SELECT * FROM public.v_report_product_master LIMIT 5;
```

```text
 prodcode |     description      | unit | current_price | price_effdate
----------+----------------------+------+---------------+---------------
 AD0001   | Toshiba Canvio 1 TB  | ea   |         58.00 | 2010-08-16
 AD0002   | WD Ultra 1TB         | ea   |         69.99 | 2010-08-16
 AD0003   | Seagate Bracuda 1TB  | ea   |         54.44 | 2010-08-16
 AD0004   | Transcend 1 TB       | ea   |         71.99 | 2010-08-16
 AK0001   | HP Pavilion DV6000   | pc   |         12.00 | 2010-05-15
```

### 3.2 Employee Job History (`get_report_employee_job_history`)
```sql
SELECT * FROM public.get_report_employee_job_history(NULL) LIMIT 5;
```

```text
 empno |   employee_name   |  effdate   | jobcode |     jobdesc      | deptcode |     deptname      |  salary
-------+-------------------+------------+---------+------------------+----------+-------------------+----------
 E-012 | Beatrice Lim      | 2025-01-01 | QA1     | QA Engineer      | QAC      | Quality Assurance | 82000.00
 E-010 | Elena Rostova     | 2024-06-01 | DEV2    | Senior Developer | IT       | Information Tech  | 95000.00
 E-016 | Victoria Sterling | 2024-02-01 | ACCT    | Accountant       | ACT      | Accounting        | 68000.00
 E-014 | Fatima Al-Mansoor | 2024-01-15 | HRS     | HR Specialist    | HRD      | Human Resource    | 58000.00
 E-011 | Carlos Mendoza    | 2023-09-01 | MKT1    | Marketing Lead   | MKT      | Marketing         | 62000.00
```
