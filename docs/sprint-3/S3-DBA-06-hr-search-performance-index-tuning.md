# [S3-DBA-06] Search Performance Check and Index Tuning for HR Module

## Sprint Task Reference
- **Task ID:** S3-DBA-06
- **Sprint:** Sprint 3 (Weeks 5-6)
- **Role:** DB Admin
- **Author:** Joe Andre Roja
- **Closes Issue:** Closes #247

---

## 1. Executive Summary

As the directory of employees, departments, and jobs scales, standard sequential scans on text fields introduce latency for real-time frontend search bars and autocomplete fields (such as those in `EmployeesPage.tsx`, `DepartmentsPage.tsx`, `JobsPage.tsx`, and report screens).

To ensure instant response times (<10ms query execution) across substring searches (`ILIKE '%query%'`) and prefix searches (`LIKE 'query%'`), this task introduces:
1. **GIN Trigram Indexes (`pg_trgm`)**: Accelerates arbitrary substring matches on `employee.firstname`, `employee.lastname`, `department.deptname`, and `job.jobdesc`.
2. **B-Tree Pattern-Ops Indexes (`varchar_pattern_ops`)**: Enables index scans for anchored prefix matching on `employee.empno`, `employee.firstname`, `employee.lastname`, `department.deptname`, and `job.jobdesc`.
3. **Partial Composite Indexes**: Optimizes queries filtering by `is_deleted = false` and sorting by `hiredate` or `(lastname, firstname)`.
4. **Execution Plan Benchmarks**: Verified with `EXPLAIN ANALYZE` demonstrating index scans and bitmap heap scans on the database engine.

---

## 2. Deployed Indexes Catalog

| Index Name | Target Table | Type | Indexed Columns / Expressions | Optimization Purpose |
| :--- | :--- | :--- | :--- | :--- |
| `idx_employee_firstname_trgm` | `employee` | GIN (`gin_trgm_ops`) | `firstname` | Substring wildcard `ILIKE '%term%'` |
| `idx_employee_lastname_trgm` | `employee` | GIN (`gin_trgm_ops`) | `lastname` | Substring wildcard `ILIKE '%term%'` |
| `idx_department_deptname_trgm` | `department` | GIN (`gin_trgm_ops`) | `deptname` | Substring wildcard `ILIKE '%term%'` |
| `idx_job_jobdesc_trgm` | `job` | GIN (`gin_trgm_ops`) | `jobdesc` | Substring wildcard `ILIKE '%term%'` |
| `idx_employee_empno_pattern` | `employee` | B-Tree (`varchar_pattern_ops`) | `empno` | Anchored prefix search `LIKE 'E-01%'` |
| `idx_employee_firstname_pattern` | `employee` | B-Tree (`varchar_pattern_ops`) | `firstname` | Prefix search `LIKE 'Ele%'` |
| `idx_employee_lastname_pattern` | `employee` | B-Tree (`varchar_pattern_ops`) | `lastname` | Prefix search `LIKE 'Ros%'` |
| `idx_department_deptname_pattern` | `department` | B-Tree (`varchar_pattern_ops`) | `deptname` | Prefix search `LIKE 'Mark%'` |
| `idx_job_jobdesc_pattern` | `job` | B-Tree (`varchar_pattern_ops`) | `jobdesc` | Prefix search `LIKE 'Dev%'` |
| `idx_employee_active_names` | `employee` | B-Tree (Partial) | `(lastname, firstname) WHERE (is_deleted = false)` | Active employee alphabetical listings |
| `idx_employee_hiredate_active` | `employee` | B-Tree (Partial) | `(hiredate DESC) WHERE (is_deleted = false)` | Active employee seniority ordering |

---

## 3. Query Execution Plan Benchmarks

### 3.1 Substring ILIKE Search (GIN Trigram Scan)

**Query:**
```sql
EXPLAIN ANALYZE 
SELECT * FROM public.employee 
WHERE firstname ILIKE '%len%';
```

**Execution Plan:**
```text
Bitmap Heap Scan on employee  (cost=2.75..3.88 rows=2 width=65) (actual time=0.028..0.030 rows=2 loops=1)
  Recheck Cond: ((firstname)::text ~~* '%len%'::text)
  Heap Blocks: exact=1
  ->  Bitmap Index Scan on idx_employee_firstname_trgm  (cost=0.00..2.75 rows=2 width=0) (actual time=0.011..0.012 rows=2 loops=1)
        Index Cond: ((firstname)::text ~~* '%len%'::text)
Planning Time: 2.495 ms
Execution Time: 0.795 ms
```
*Result: The PostgreSQL query planner accurately utilizes `idx_employee_firstname_trgm` to locate matching records in under 1 millisecond.*

---

### 3.2 Anchored Prefix Code Search (B-Tree Pattern Ops Scan)

**Query:**
```sql
EXPLAIN ANALYZE 
SELECT * FROM public.employee 
WHERE empno LIKE 'E-01%';
```

**Execution Plan:**
```text
Index Scan using idx_employee_empno_pattern on employee  (cost=0.14..2.52 rows=8 width=65) (actual time=0.056..0.060 rows=8 loops=1)
  Index Cond: (((empno)::text ~>=~ 'E-01'::text) AND ((empno)::text ~<~ 'E-02'::text))
  Filter: ((empno)::text ~~ 'E-01%'::text)
Planning Time: 1.716 ms
Execution Time: 0.161 ms
```
*Result: Direct index scan execution in 0.16 ms via range-bounded operators (`~>=~` and `~<~`).*

---

## 4. Verification Summary

All DDL statements in `docs/sprint-3/sql/V3_6__hr_search_performance_and_index_tuning.sql` have been executed on the production PostgreSQL database. Table statistics were refreshed via `ANALYZE` for the query optimizer.
