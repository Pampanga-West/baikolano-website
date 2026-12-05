# S3-DBA-03: Link app_user.empno to Employee

## Task Overview
- **Task ID:** `S3-DBA-03`
- **Role:** DB Admin (`JoeAndreRoja`)
- **Sprint:** Sprint 3
- **Related Issue:** Closes #241
- **Date:** 2026-11-30

---

## 1. Problem Statement
In HOPE ERP, security user accounts (`public.app_user`) manage authentication credentials, roles (Superadmin, Admin, User), and system permissions. However, organizational HR data resides in `public.employee`, storing personal details, career timelines, hire/separation dates, and departmental assignments.

Prior to this migration:
- User accounts operated disconnected from the employee directory.
- Audit trails and sales transaction attribution could not unambiguously link system logins to specific employee personnel records.
- Referential integrity could not verify whether an active user account was tied to an employee profile.

---

## 2. Solution Architecture

### A. Schema Enhancement
We altered `public.app_user` to introduce `empno` with a strict foreign key relationship to `public.employee(empno)`:
```sql
ALTER TABLE public.app_user
  ADD COLUMN IF NOT EXISTS empno character varying(10);

ALTER TABLE public.app_user
  ADD CONSTRAINT fk_app_user_employee
  FOREIGN KEY (empno) REFERENCES public.employee(empno)
  ON UPDATE CASCADE
  ON DELETE RESTRICT;
```
- **Referential Action (`ON UPDATE CASCADE`):** If an employee's identifier is modified, linked user accounts remain synchronized automatically.
- **Referential Action (`ON DELETE RESTRICT`):** An employee record cannot be physically removed while an active `app_user` is associated with them.

### B. Indexing
To accelerate joins between user accounts and employee records:
```sql
CREATE INDEX IF NOT EXISTS idx_app_user_empno
  ON public.app_user (empno)
  WHERE empno IS NOT NULL;
```

### C. Stored RPC Procedure
Created `public.link_user_to_employee(p_user_id, p_empno)` enabling secure, transactional linking with validation that the specified `empno` exists in `public.employee`.

---

## 3. Database Verification & Test Results
Verified against live Supabase PostgreSQL database `hwebcmeyxqxjwysfmphh`:
1. `information_schema.columns` confirms `empno` column exists on `public.app_user` (`character varying(10)`).
2. `information_schema.table_constraints` confirms foreign key `fk_app_user_employee` active.
3. Test insertion with a non-existent `empno` triggers `ERRCODE 23503` (foreign key violation).
4. Linking a valid employee (e.g., `E-001`, `00001`) persists correctly and returns `true`.
