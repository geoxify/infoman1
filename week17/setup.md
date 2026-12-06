# INFOMAN1 Week 17 — Clean Setup, Run, Backup & Restore Guide

**Release Bundle:** [`./release/`](./release/)  
**Linked Application Branch:** [`webdev2` branch `week17`](https://github.com/geoxify/webdev2/tree/week17)  
**Verified Tools:** MySQL Community Server `26.7.0` (`Win64 on x86_64`, InnoDB), Java `24.0.2` (target `17`), Spring Boot `4.1.2`

---

## 1. Clean Database Installation (Independent of Author's Laptop)

1. Confirm MySQL Server (`8.0.16+` / `26.7.0`) is running locally on `localhost:3306`.
2. Connect as a privileged maintainer (`root@localhost`) and create a **new empty database** (e.g., `vetclinic_db` on a clean machine, or `vetclinic_clean_check` when verifying alongside an existing database):
   ```sql
   CREATE DATABASE IF NOT EXISTS vetclinic_db
     CHARACTER SET utf8mb4
     COLLATE utf8mb4_0900_ai_ci;
   ```
3. Run the release SQL files in exact order:
   ```powershell
   mysql -u root -p vetclinic_db < release\schema.sql
   mysql -u root -p vetclinic_db < release\auth_schema.sql
   mysql -u root -p vetclinic_db < release\seed.sql
   mysql -u root -p vetclinic_db < release\views.sql
   ```
4. Substitute `<TARGET_DB>`, `<LOCAL_APP_PASSWORD>`, and `<LOCAL_REPORT_PASSWORD>` in a temporary copy of `release/access_control.sql` **outside** the Git repository, pipe it to `mysql -u root -p`, and delete the temporary copy.

---

## 2. Application Configuration, Account Provisioning & Smoke Test

1. From the `webdev2` (`week17`) root, build the packaged executable JAR:
   ```powershell
   .\mvnw.cmd clean verify
   ```
   Artifact produced: `target\webdev2-0.0.1-SNAPSHOT.jar` (contains **no** `application-local.properties`).
2. Supply runtime configuration strictly via environment variables (placeholders shown; never commit real passwords):
   ```powershell
   $env:SERVER_PORT = "8080"
   $env:DB_URL = "jdbc:mysql://localhost:3306/vetclinic_db"
   $env:DB_USERNAME = "vetclinic_app"
   $env:DB_PASSWORD = "<LOCAL_APP_PASSWORD>"
   ```
3. On a fresh database where `clinic_user` is empty, run **once** with `SEED_DEMO_USERS=true` and temporary `DEMO_MANAGER_PASSWORD` / `DEMO_READER_PASSWORD` / `DEMO_OWNER_PASSWORD` env vars so `ClinicUserSeeder` writes BCrypt (`strength=12`) hashes into `clinic_user`. Then restart with `SEED_DEMO_USERS=false` and clear the demo password variables:
   ```powershell
   java -jar target\webdev2-0.0.1-SNAPSHOT.jar --spring.profiles.active=release
   ```
4. **Smoke Test:**
   - Health probe: `GET http://localhost:8080/api/health` → `200 OK` `{"status":"UP","database":"UP"}`.
   - Open `http://localhost:8080/`, sign in as `clinic_manager`, verify pets/owners/appointments/report load and persist across restart.

---

## 3. Logical Backup (`mysqldump`)

Never grant `SELECT`/`SHOW VIEW`/backup administration globally to `vetclinic_app`. Provision separate scoped accounts via `release/backup_restore_setup.sql` (`'vetclinic_backup'@'localhost'` and `'vetclinic_restore'@'localhost'`).

1. Freeze DDL changes during the backup window.
2. Export **only** the project database (no `--all-databases`, no `mysql` system schema, no `--databases` `CREATE DATABASE` / `USE` header):
   ```powershell
   mysqldump -u vetclinic_backup -p --single-transaction --no-tablespaces vetclinic_db > C:\temp\vetclinic_backup.sql
   ```
3. Inspect `C:\temp\vetclinic_backup.sql` before importing:
   - Confirm no `CREATE DATABASE` or `USE vetclinic_db` statements appear.
   - Check view `DEFINER` clauses (`/*!50013 DEFINER=... SQL SECURITY DEFINER */`): if the source `DEFINER` was `'root'@'localhost'`, a non-`SUPER` restore account (`vetclinic_restore`) cannot impersonate `'root'@'localhost'`. Either strip/replace the `DEFINER` clause to `'vetclinic_restore'@'localhost'` (or omit `DEFINER` so the restoring maintainer owns the view) before restoring, or reinstall views cleanly with `release/views.sql` as the target schema owner.

---

## 4. Safe Restore Into a New Empty Target (`vetclinic_restore_check`)

1. Ensure the target database exists and is **empty** (`vetclinic_restore_check`), never overwriting `vetclinic_db`.
2. Restore the inspected dump as `vetclinic_restore`:
   ```powershell
   mysql -u vetclinic_restore -p vetclinic_restore_check < C:\temp\vetclinic_backup.sql
   ```
3. Re-apply least-privilege runtime and reporting grants for `vetclinic_restore_check` from `release/access_control.sql` (dumps of a single application schema do not export `mysql.user` accounts or grants).
4. Verify table row counts, selected business rows, `v_appointment_schedule` / `v_pet_owner_directory` / `v_veterinarian_workload` results, `CHECK`/`FK` constraints, and that `'vetclinic_app'@'localhost'` cannot execute `CREATE TABLE` in `vetclinic_restore_check`.
5. Point a separate packaged Spring Boot instance (`SERVER_PORT=8081`, `DB_URL=jdbc:mysql://localhost:3306/vetclinic_restore_check`) at the restored target and execute the core workflow (login, read, create/complete visit, rollback check).

---

## 5. Troubleshooting

- **`ERROR 1227 (42501): Access denied; you need SUPER / SET_USER_ID / SET_ANY_DEFINER` during restore:** The dump contains `DEFINER='root'@'localhost'` on views. Strip the `DEFINER=...` clause (so the restore account becomes the view definer) or run `release/views.sql` using the target schema maintainer.
- **`ERROR 1142` when Spring Boot starts:** Confirm `spring.jpa.hibernate.ddl-auto=none` is active (via `application.properties` / `--spring.profiles.active=release`); `vetclinic_app` intentionally lacks DDL privileges.
- **`vetclinic_report` denied after restore:** Account grants live in `mysql` system tables and are not included in single-database dumps; re-run `access_control.sql` targeting the restored database.
