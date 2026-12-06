# INFOMAN1 Week 17 — F5: Backup & Restore Rehearsal Report

**Source Database:** `vetclinic_db` (synthetic baseline dataset)  
**Restore Target Database:** `vetclinic_restore_check` (brand-new empty database; `vetclinic_db` was never dropped or overwritten)  
**Clean-Install Target Database:** `vetclinic_clean_check` (separate empty target verifying [`./release/`](./release/) clean installation)  
**Rehearsal Date:** `2026-12-06`

---

## 1. Tool Versions & Scoped Identities

| Component | Version / Identity | Scope & Privileges |
|---|---|---|
| MySQL Server & Client | `MySQL Community Server 26.7.0` (`Win64 on x86_64`, InnoDB) | `localhost:3306` |
| `mysqldump` | `Distrib 26.7.0` (`Win64 on x86_64`) | Logical dump client |
| Java / Spring Boot | Oracle JDK `24.0.2` (target `17`), Spring Boot `4.1.2` | Packaged artifact `webdev2-0.0.1-SNAPSHOT.jar` |
| Backup Identity | `'vetclinic_backup'@'localhost'` | `SELECT, SHOW VIEW, LOCK TABLES` on `vetclinic_db.*` only |
| Restore Identity | `'vetclinic_restore'@'localhost'` | DDL/DML/View restore privileges on `vetclinic_restore_check.*` & `vetclinic_clean_check.*` only |
| Runtime App Identity | `'vetclinic_app'@'localhost'` | DML-only (`SELECT, INSERT, UPDATE, DELETE`) on `vetclinic_db`, `vetclinic_restore_check`, `vetclinic_clean_check` (zero DDL) |

---

## 2. Commands Executed & Portability Findings (Secrets Omitted)

### A. Initial `--single-transaction` Privilege Check
```powershell
mysqldump -u vetclinic_backup -p --single-transaction --no-tablespaces vetclinic_db > backup_raw.sql
```
- **Observed Result:** `mysqldump: Couldn't execute 'FLUSH /*!40101 LOCAL */ TABLES': Access denied; you need (at least one of) the RELOAD or FLUSH_TABLES privilege(s) for this operation (1227)`.
- **Root Cause & Decision:** MySQL 26.7.0 requires `FLUSH_TABLES` (or `RELOAD`) when `--single-transaction` runs `FLUSH LOCAL TABLES`. Rather than granting global `RELOAD` or `SUPER`, schema changes were frozen during the rehearsal window and the dump executed using table locks (`--no-tablespaces`) with `--set-gtid-purged=OFF` and `--skip-add-locks` (and avoiding `2>&1` stdout/stderr mixing into the `.sql` file).

### B. Clean Logical Export (No `CREATE DATABASE` / `USE`, No GTIDs)
```powershell
mysqldump -u vetclinic_backup -p --no-tablespaces --set-gtid-purged=OFF --skip-add-locks --result-file=C:\temp\vetclinic_backup_nolk.sql vetclinic_db
```
- **Inspection Confirmed:** Zero `CREATE DATABASE` or `USE vetclinic_db` statements; exports all 6 tables (`owner`, `veterinarian`, `pet`, `appointment`, `vaccination_record`, `clinic_user`) and 3 views.
- **View `DEFINER` Portability Check:** Importing the unmodified dump as `'vetclinic_restore'@'localhost'` failed at line 277 with:
  `ERROR 1227 (42000): Access denied; you need (at least one of) the SUPER or SET_ANY_DEFINER privilege(s) for this operation`
  because the source views carried `/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */`.
- **Resolution Without Embedding Root Credentials:** Cleaned partial objects in `vetclinic_restore_check`, stripped the source-specific `DEFINER=`root`@`localhost` ` clause from the inspected dump so MySQL evaluates `/*!50013 SQL SECURITY DEFINER */` under the authorized `'vetclinic_restore'@'localhost'` account, and restored cleanly (`RESTORE_EXIT_CODE=0`):
  ```powershell
  mysql -u vetclinic_restore -p vetclinic_restore_check < C:\temp\vetclinic_backup_portable.sql
  ```
- **Committed Sanitized Sample:** [`./release/backup_sanitized.sql`](./release/backup_sanitized.sql) preserves the exact portable dump structure with `clinic_user` BCrypt hashes redacted to `<SANITIZED_BCRYPT_HASH>`.

---

## 3. Restored Verification Results (`vetclinic_restore_check`)

Raw logs: [`./evidence/restore_verification.txt`](./evidence/restore_verification.txt), [`./evidence/restore_app_workflow.txt`](./evidence/restore_app_workflow.txt), and [`./evidence/clean_install_verification.txt`](./evidence/clean_install_verification.txt).

### Table Counts & View Ownership
| Check | Source (`vetclinic_db`) | Restored (`vetclinic_restore_check`) | Clean Install (`vetclinic_clean_check`) | Status |
|---|---:|---:|---:|---|
| `owner` rows | `4` | `4` | `4` | **Match** |
| `veterinarian` rows | `3` | `3` | `3` | **Match** |
| `pet` rows | `6` | `6` | `6` | **Match** |
| `appointment` rows | `6` | `6` | `6` | **Match** |
| `vaccination_record` rows | `6` | `6` | `6` | **Match** |
| `clinic_user` rows | `3` | `3` | `0` *(populated on opt-in boot)* | **Expected** |
| Views (`v_appointment_schedule`, `v_pet_owner_directory`, `v_veterinarian_workload`) | `3` (`root@localhost`) | `3` (`vetclinic_restore@localhost`) | `3` (`vetclinic_restore@localhost`) | **Portable** |

### Selected Restored Business Rows & View Checks (`vetclinic_restore_check`)
- **Pets & Owners:** `1 | MC-2026-001 | Bantay | Dog | Carlos Mendoza` through `6 | MC-2026-006 | Bella | Cat | Maria Santos`.
- **`v_veterinarian_workload`:** `Dr. Roberto Cruz`: `2` appts, `0` scheduled, `950.00`; `Dr. Elena Torres`: `3` appts, `2` scheduled, `2000.00`; `Dr. Samuel Navarro`: `1` appt, `0` scheduled, `700.00`.

### Restored Constraint & Least-Privilege Verification (`vetclinic_app@localhost` on `vetclinic_restore_check`)
- **DDL Denial (`CREATE TABLE unauthorized_restore_probe`):** `ERROR 1142 (42000): CREATE command denied to user 'vetclinic_app'@'localhost'`.
- **CHECK Constraint (`age = -2`):** `ERROR 3819 (HY000): Check constraint 'chk_pet_age' is violated.`
- **FK Constraint (`owner_id = 999999`):** `ERROR 1452 (23000): Cannot add or update a child row: a foreign key constraint fails`.
- **UNIQUE Constraint (`MC-2026-001`):** `ERROR 1062 (23000): Duplicate entry 'MC-2026-001' for key 'pet.uk_pet_microchip'`.

### Packaged Application Instance Pointed at `vetclinic_restore_check` (`http://localhost:8081`)
Launched `java -jar webdev2\target\webdev2-0.0.1-SNAPSHOT.jar --spring.profiles.active=release` from a clean directory with `SERVER_PORT=8081` and `DB_URL=jdbc:mysql://localhost:3306/vetclinic_restore_check`:
1. `GET /api/health` → `{"status":"UP","database":"UP"}`
2. `POST /api/auth/login` (`clinic_manager`) → `200 OK` (`ROLE_MANAGER`)
3. `GET /api/pets` → `totalElements=6`; `GET /api/reports/workload` → `rows=3, vet1Fee=950`
4. `POST /api/appointments/book` → `id=14, status=SCHEDULED, fee=750`
5. `POST /api/appointments/14/complete-visit` (duplicate `Anti-Rabies`, `2026-05-10`) → `HTTP 409` (rolled back; `GET /api/appointments/14` remained `SCHEDULED`, `fee=750`)
6. `POST /api/appointments/14/complete-visit` (`Restore Check Booster`, `2026-12-30`) → `200 OK` (`status=COMPLETED, fee=1100`)
