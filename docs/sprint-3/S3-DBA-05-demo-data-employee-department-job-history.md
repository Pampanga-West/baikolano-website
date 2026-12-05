# [S3-DBA-05] Demo Data for Employee, Department, Job, and Job History

## Sprint Task Reference
- **Task ID:** S3-DBA-05
- **Sprint:** Sprint 3 (Weeks 5-6)
- **Role:** DB Admin
- **Author:** Joe Andre Roja
- **Closes Issue:** Closes #245

---

## 1. Executive Summary

To support frontend verification, QA test automation (`S3-TST-01` through `S3-TST-06`), and stakeholder demonstrations for the **Human Resources (HR)** module in Sprint 3, realistic seed datasets have been structured and applied directly to the database.

The dataset introduces:
1. **Department Master Coverage:** Active core business units (`MKT`, `LOG`, `QAC`, `RND`) and an archived department (`LEG`) to validate status filter tabs (`All`, `Active`, `Inactive`) in `DepartmentsPage.tsx`.
2. **Job Catalog Diversification:** Real-world positions across software engineering, quality assurance, and marketing (`DEV1`, `DEV2`, `QA1`, `MKT1`), including an archived role (`ARCH`) to validate role CRUD and soft-deletion flows in `JobsPage.tsx`.
3. **Employee Directory Depth:** Profiles spanning diverse demographics, hire dates, and employment statuses (both active staff and separated/soft-deleted personnel) to validate filter tabs and employee reporting (`Active Employees` vs `All Employees`).
4. **Career Progression & Timeline History:** Real-world milestones showcasing promotions, departmental transfers, and multi-year salary growth in `jobhistory`, confirming proper timeline rendering in `JobTimelineModal.tsx`.

---

## 2. Seed Data Catalog

### 2.1 Department Master Dataset

| Dept Code (`deptcode`) | Department Name (`deptname`) | Status (`is_deleted`) | Purpose |
| :--- | :--- | :--- | :--- |
| `MKT` | Marketing | Active (`false`) | Marketing & Communications division |
| `LOG` | Logistics | Active (`false`) | Logistics & Supply Chain operations |
| `QAC` | Quality Assurance | Active (`false`) | Quality Assurance & Compliance testing |
| `RND` | Research & Dev | Active (`false`) | Research & Engineering innovation |
| `LEG` | Archived Legal | Inactive (`true`) | Soft-deleted legal unit for filter testing |

### 2.2 Job Catalog Dataset

| Job Code (`jobcode`) | Job Title (`jobdesc`) | Status (`is_deleted`) | Purpose |
| :--- | :--- | :--- | :--- |
| `DEV1` | Junior Developer | Active (`false`) | Entry-level engineering role |
| `DEV2` | Senior Developer | Active (`false`) | Senior engineering & architecture |
| `QA1` | QA Engineer | Active (`false`) | Automated testing & QA specialist |
| `MKT1` | Marketing Lead | Active (`false`) | Marketing campaign lead |
| `ARCH` | Archived Role | Inactive (`true`) | Soft-deleted job title for filter testing |

### 2.3 Employee Directory Dataset

| Emp No (`empno`) | First Name | Last Name | Gender | Hire Date | Separation Date | Status (`is_deleted`) |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `E-010` | Elena | Rostova | `F` | `2022-03-15` | `NULL` | Active (`false`) |
| `E-011` | Carlos | Mendoza | `M` | `2021-08-01` | `NULL` | Active (`false`) |
| `E-012` | Beatrice | Lim | `F` | `2023-01-10` | `NULL` | Active (`false`) |
| `E-013` | David | Chen | `M` | `2020-05-20` | `NULL` | Active (`false`) |
| `E-014` | Fatima | Al-Mansoor | `F` | `2022-11-01` | `NULL` | Active (`false`) |
| `E-015` | Samuel | Jackson | `M` | `2019-04-12` | `2025-12-31` | Inactive (`true`) |
| `E-016` | Victoria | Sterling | `F` | `2024-02-01` | `NULL` | Active (`false`) |
| `E-017` | Brandon | Walsh | `M` | `2018-09-15` | `2024-06-30` | Inactive (`true`) |

### 2.4 Job History Career Milestones

| Employee | Effective Date (`effdate`) | Job Code | Department | Salary | Milestone Type |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `E-010` (Elena Rostova) | `2022-03-15` | `DEV1` | `IT` | `$65,000.00` | Initial Hire |
| `E-010` (Elena Rostova) | `2024-06-01` | `DEV2` | `IT` | `$95,000.00` | Promotion to Senior |
| `E-011` (Carlos Mendoza) | `2021-08-01` | `SA1` | `BR1` | `$48,000.00` | Initial Hire (Sales) |
| `E-011` (Carlos Mendoza) | `2023-09-01` | `MKT1` | `MKT` | `$62,000.00` | Department Transfer & Promotion |
| `E-012` (Beatrice Lim) | `2023-01-10` | `QA1` | `QAC` | `$70,000.00` | Initial Hire |
| `E-012` (Beatrice Lim) | `2025-01-01` | `QA1` | `QAC` | `$82,000.00` | Annual Merit Increment |
| `E-013` (David Chen) | `2020-05-20` | `CLK2` | `LOG` | `$50,000.00` | Initial Hire |
| `E-013` (David Chen) | `2023-04-01` | `SPVR` | `LOG` | `$75,000.00` | Promotion to Supervisor |
| `E-014` (Fatima Al-Mansoor) | `2022-11-01` | `CLK1` | `HRD` | `$42,000.00` | Initial Hire |
| `E-014` (Fatima Al-Mansoor) | `2024-01-15` | `HRS` | `HRD` | `$58,000.00` | Promotion to HR Specialist |
| `E-015` (Samuel Jackson) | `2019-04-12` | `WMAN` | `WHS` | `$40,000.00` | Initial Hire |
| `E-015` (Samuel Jackson) | `2022-01-01` | `SPVR` | `WHS` | `$60,000.00` | Promotion |
| `E-016` (Victoria Sterling) | `2024-02-01` | `ACCT` | `ACT` | `$68,000.00` | Initial Hire |
| `E-017` (Brandon Walsh) | `2018-09-15` | `PR1` | `IT` | `$55,000.00` | Initial Hire |
| `E-017` (Brandon Walsh) | `2021-03-01` | `PR2` | `IT` | `$78,000.00` | Promotion |

---

## 3. Database Verification & Execution

The SQL seed script `docs/sprint-3/sql/V3_5__demo_data_employee_department_job_history.sql` was verified against PostgreSQL constraints:
- All primary keys (`deptcode`, `jobcode`, `empno`, `(empno, jobcode, effdate)`) are enforced with `ON CONFLICT DO UPDATE`.
- Foreign keys (`jobhistory_deptcode_fkey`, `jobhistory_jobcode_fkey`, `jobhistory_empno_fkey`) are strictly respected.
- Character length limits (`deptcode` <= 3, `deptname` <= 20, `jobcode` <= 4, `jobdesc` <= 20, `empno` <= 5) are verified.
- Non-negative salary check constraint (`salary_ck`) passes without issue.
