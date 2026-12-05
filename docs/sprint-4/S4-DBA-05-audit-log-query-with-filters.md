# [S4-DBA-05] Audit Log Query with Filters

## Sprint Task Reference
- **Task ID:** S4-DBA-05
- **Sprint:** Sprint 4 (Weeks 7-8)
- **Role:** DB Admin
- **Author:** Joe Andre Roja
- **Closes Issue:** Closes #269

---

## 1. Executive Summary

To support the Superadmin Audit Log Viewer (`AuditLogPage.tsx`, `S4-DEV-08`) with fast server-side filtering and pagination, this migration adds:
1. **Audit Log Indexes**: B-Tree indexes on `(action_at DESC)`, `(table_name, action_at DESC)`, `(action)` and GIN trigram indexes on `action_by` and `record_key`.
2. **Normalized View (`v_audit_log_entries`)**: Exposes chronological audit records (`ORDER BY action_at DESC, audit_id DESC`).
3. **Filtered Query Function (`query_audit_logs`)**: Supports filtering by `p_table_name`, `p_action`, `p_action_by`, `p_record_key`, `p_from_date` / `p_to_date` (with validation), free-text `p_search` (including JSONB `old_values` and `new_values`), and `p_limit` / `p_offset` pagination with `total_count`.

---

## 2. Database Objects Provisioned

| Object Name | Type | Purpose |
| :--- | :--- | :--- |
| `idx_audit_log_action_at_desc` | B-Tree Index | Fast reverse-chronological sorting |
| `idx_audit_log_table_action_at` | Composite B-Tree Index | Fast per-table audit trail lookups |
| `idx_audit_log_action` | B-Tree Index | Fast action filtering (`ADD`, `EDIT`, `DELETE`, `RESTORE`, etc.) |
| `idx_audit_log_action_by_trgm` | GIN Trigram Index | Fast `ILIKE '%user%'` matching on `action_by` |
| `idx_audit_log_record_key_trgm` | GIN Trigram Index | Fast `ILIKE '%key%'` matching on `record_key` |
| `public.v_audit_log_entries` | View | Chronological audit log view |
| `public.query_audit_logs(...)` | PL/pgSQL Function | Multi-criteria filtered & paginated audit query |

---

## 3. Live Verification Samples

### 3.1 Filter by Table (`table_name = 'sales'`)
```sql
SELECT audit_id, table_name, action, record_key, action_by, total_count
FROM public.query_audit_logs('sales', NULL, NULL, NULL, NULL, NULL, NULL, 5, 0);
```

```text
 audit_id | table_name | action  | record_key |        action_by        | total_count
----------+------------+---------+------------+-------------------------+-------------
      383 | sales      | RESTORE | T-103      | superadmin@hope.example |          74
      382 | sales      | RESTORE | T-103      | authenticator           |          74
      381 | sales      | DELETE  | T-103      | superadmin@hope.example |          74
      380 | sales      | DELETE  | T-103      | authenticator           |          74
      371 | sales      | ADD     | T-103      | tester@hope.example     |          74
```

### 3.2 Filter by Action (`action = 'DELETE'`)
```sql
SELECT audit_id, table_name, action, record_key, action_by, total_count
FROM public.query_audit_logs(NULL, 'DELETE', NULL, NULL, NULL, NULL, NULL, 5, 0);
```

```text
 audit_id | table_name  | action |  record_key  |        action_by        | total_count
----------+-------------+--------+--------------+-------------------------+-------------
      381 | sales       | DELETE | T-103        | superadmin@hope.example |          91
      380 | sales       | DELETE | T-103        | authenticator           |          91
      379 | payment     | DELETE | OR-1014      | tester@hope.example     |          91
      378 | payment     | DELETE | OR-1014      | authenticator           |          91
      375 | salesdetail | DELETE | T-103/AD0001 | tester@hope.example     |          91
```
