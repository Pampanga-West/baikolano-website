# [S3-DBA-07] Database Backup and Restore Script and Documentation

## Sprint Task Reference
- **Task ID:** S3-DBA-07
- **Sprint:** Sprint 3 (Weeks 5-6)
- **Role:** DB Admin
- **Author:** Joe Andre Roja
- **Closes Issue:** Closes #249

---

## 1. Executive Summary

As enterprise datasets expand across Authentication, Customer CRM, Product Inventory, Human Resources, and Sales modules, establishing a dependable backup, verification, and disaster-recovery mechanism is essential.

This deliverable provides an automated, cross-platform backup and recovery pipeline:
1. **Core Backup Engine (`scripts/backup-restore.js`)**: A zero-dependency Node.js CLI utility that communicates directly with the database engine via PostgREST/PostgreSQL, eliminating external binary dependencies and running seamlessly across Windows, macOS, and Linux.
2. **Platform Shell Wrappers**:
   - `scripts/backup_restore.sh`: POSIX shell script optimized for Linux/macOS and CI/CD pipelines.
   - `scripts/backup_restore.ps1`: Native PowerShell automation script for Windows workstations and Task Scheduler.
3. **Database Integrity & Auditing Views (`docs/sprint-3/sql/V3_7__backup_restore_utilities.sql`)**:
   - `v_database_row_counts`: Real-time breakdown of total, active, and soft-deleted rows per table.
   - `v_database_integrity_summary`: Live relational check tracking broken foreign key links or orphan records.
4. **Disaster Recovery Playbook**: Operational protocols for snapshot generation, backup integrity verification, dry-run simulation, and live restoration.

---

## 2. Table Dependency & Restoration Topology

To ensure foreign key constraints (`jobhistory_deptcode_fkey`, `jobhistory_jobcode_fkey`, `sales_custno_fkey`, `salesdetail_transno_fkey`, etc.) are never violated during ingestion, tables are extracted and restored in strict topological dependency order:

```mermaid
flowchart TD
  subgraph Parent Entities
    D["department"]
    J["job"]
    C["customer"]
    P["product"]
    U["app_user"]
  end

  subgraph Dependent Entities
    E["employee"]
    PH["pricehist"]
    UP["user_permission"]
    S["sales"]
  end

  subgraph Leaf Entities
    JH["jobhistory"]
    SD["salesdetail"]
    PAY["payment"]
    AUD["audit_log"]
  end

  D --> E
  J --> JH
  D --> JH
  E --> JH
  P --> PH
  C --> S
  E --> S
  S --> SD
  P --> SD
  S --> PAY
  U --> UP
```

### Table Processing Hierarchy

| Step | Table Name | Key Constraints | Primary Key (`ON CONFLICT` Target) | Dependency |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `department` | Unique dept codes | `(deptcode)` | None |
| 2 | `job` | Unique job codes | `(jobcode)` | None |
| 3 | `employee` | Employee master catalog | `(empno)` | None |
| 4 | `jobhistory` | Career milestones & salaries | `(empno, jobcode, effdate)` | `employee`, `job`, `department` |
| 5 | `customer` | Customer CRM entities | `(custno)` | None |
| 6 | `product` | Inventory merchandise | `(prodcode)` | None |
| 7 | `pricehist` | Temporal price points | `(effdate, prodcode)` | `product` |
| 8 | `app_user` | Auth credentials & roles | `(id)` | None |
| 9 | `user_permission` | Granular action rights | `(id)` | `app_user` |
| 10 | `sales` | Transaction headers | `(transno)` | `customer`, `employee` |
| 11 | `salesdetail` | Order line items | `(transno, prodcode)` | `sales`, `product` |
| 12 | `payment` | Accounts receivable ledger | `(orno)` | `sales` |
| 13 | `audit_log` | Security audit trail | `(id)` | None |

---

## 3. Command Usage & Syntax

### 3.1 Node.js Core Utility (`scripts/backup-restore.js`)

```bash
# Check live table status and record counts
node scripts/backup-restore.js status

# Export database into SQL format (with ON CONFLICT UPSERT clauses)
node scripts/backup-restore.js backup --format=sql --out=backups

# Export database into JSON snapshot format
node scripts/backup-restore.js backup --format=json --out=backups

# Verify integrity and structure of an exported backup file
node scripts/backup-restore.js verify backups/backup_YYYY-MM-DDTHH-MM-SS.json

# Perform a dry-run restoration (validates payload without database writes)
node scripts/backup-restore.js restore backups/backup_YYYY-MM-DDTHH-MM-SS.json --dry-run

# Execute full live restoration
node scripts/backup-restore.js restore backups/backup_YYYY-MM-DDTHH-MM-SS.json
```

### 3.2 Linux / macOS Shell Script (`scripts/backup_restore.sh`)

```bash
chmod +x scripts/backup_restore.sh

# Status inspection
./scripts/backup_restore.sh status

# Full backup
./scripts/backup_restore.sh backup --format=sql

# Validation
./scripts/backup_restore.sh verify backups/backup_latest.json

# Restoration with dry-run
./scripts/backup_restore.sh restore backups/backup_latest.json --dry-run
```

### 3.3 Windows PowerShell Script (`scripts/backup_restore.ps1`)

```powershell
# Live table status
.\scripts\backup_restore.ps1 status

# Backup creation
.\scripts\backup_restore.ps1 backup -Format sql

# Verification
.\scripts\backup_restore.ps1 verify -Path backups\backup_latest.json

# Dry-run restoration
.\scripts\backup_restore.ps1 restore -Path backups\backup_latest.json -DryRun

# Live database restoration
.\scripts\backup_restore.ps1 restore -Path backups\backup_latest.json
```

---

## 4. Administrative Database Views

The migration `docs/sprint-3/sql/V3_7__backup_restore_utilities.sql` provisions two administrative views:

### 4.1 Table Status View (`v_database_row_counts`)
Monitors row totals, active counts, and soft-deleted records across all tables:
```sql
SELECT * FROM public.v_database_row_counts;
```

**Live Verification Output:**
```text
 table_name  | total_rows | active_rows | inactive_rows 
-------------+------------+-------------+---------------
 department  |         13 |          12 |             1
 job         |         19 |          18 |             1
 employee    |         43 |          41 |             2
 jobhistory  |         69 |          69 |             0
 customer    |         93 |          91 |             2
 product     |         69 |          68 |             1
 pricehist   |         95 |          95 |             0
 sales       |        146 |         136 |            10
 salesdetail |        328 |         325 |             3
 payment     |        181 |         172 |             9
 app_user    |         18 |          17 |             1
 audit_log   |        416 |         416 |             0
```

### 4.2 Relational Integrity View (`v_database_integrity_summary`)
Audits all primary and foreign key pairings to certify that no orphaned records exist before or after restoration:
```sql
SELECT * FROM public.v_database_integrity_summary;
```

**Live Verification Output:**
```text
        relationship         | orphan_count 
-----------------------------+--------------
 jobhistory -> employee      |            0
 jobhistory -> job           |            0
 jobhistory -> department    |            0
 pricehist -> product        |            0
 salesdetail -> sales        |            0
 sales -> customer           |            0
 payment -> sales            |            0
```
*Integrity Status: 100% (Zero orphaned rows detected).*

---

## 5. Automated Scheduling & Disaster Recovery Protocol

### 5.1 Automated Cron Scheduling (Linux / Unix)
Add to crontab via `crontab -e`:
```bash
# Execute full database backup every night at 02:00 AM
0 2 * * * /path/to/baikolano-website/scripts/backup_restore.sh backup --format=sql >> /var/log/db_backup.log 2>&1
```

### 5.2 Windows Task Scheduler (PowerShell)
```powershell
$Action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File C:\baikolano-website\scripts\backup_restore.ps1 backup -Format sql"
$Trigger = New-ScheduledTaskTrigger -Daily -At "2:00AM"
Register-ScheduledTask -TaskName "Baikolano_ERP_DB_Backup" -Action $Action -Trigger $Trigger -Description "Daily automated backup for Baikolano ERP database."
```

### 5.3 Disaster Recovery Procedure
1. **Assess Incident**: Identify affected tables or state regression timestamp.
2. **Select Latest Backup**: Choose the most recent verified backup file from `backups/`.
3. **Verify Archive**: Run `node scripts/backup-restore.js verify <file>` to guarantee data structure.
4. **Simulate Ingestion**: Execute `node scripts/backup-restore.js restore <file> --dry-run`.
5. **Execute Live Restoration**: Run `node scripts/backup-restore.js restore <file>`.
6. **Confirm Integrity**: Query `SELECT * FROM public.v_database_integrity_summary;` to confirm 0 orphan records.
