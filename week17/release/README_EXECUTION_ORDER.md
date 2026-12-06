# INFOMAN1 Week 17 — Release SQL Bundle Execution Order

**Target MySQL Version:** MySQL Community Server 8.0.16+ / 26.7.0 (`InnoDB`, `utf8mb4_0900_ai_ci`)  
**Matching Application Release:** `webdev2` branch `week17` (`spring.jpa.hibernate.ddl-auto=none`)

---

## 1. Prerequisites & Ownership

- **Schema Maintainer Account:** Execute DDL, seed, views, and privilege grants using a privileged maintainer account (e.g., `root@localhost` or a dedicated schema owner). **Never** run the Spring Boot application as `root`.
- **No Destructive Resets:** None of the release scripts execute `DROP DATABASE` or `TRUNCATE`. Create a new empty database first (for example `vetclinic_db`, or a clean verification target such as `vetclinic_clean_check`).

---

## 2. Exact Clean-Install Execution Order

Run the following steps in strict parent-to-child order against the new empty database:

1. **Create the empty project database** (as maintainer):
   ```sql
   CREATE DATABASE IF NOT EXISTS vetclinic_db
     CHARACTER SET utf8mb4
     COLLATE utf8mb4_0900_ai_ci;
   ```
2. **`schema.sql`** — Creates the 5 core clinic domain tables (`owner`, `veterinarian`, `pet`, `appointment`, `vaccination_record`) with all `PRIMARY KEY`, `UNIQUE`, `FOREIGN KEY`, and `CHECK` constraints:
   ```powershell
   mysql -u root -p vetclinic_db < release/schema.sql
   ```
3. **`auth_schema.sql`** — Migration `001` (from Week 15): creates the `clinic_user` authentication table (`username` `UNIQUE`, `role` `CHECK`, `owner_id` `FK`, `password_hash` for BCrypt):
   ```powershell
   mysql -u root -p vetclinic_db < release/auth_schema.sql
   ```
4. **`seed.sql`** — Loads deterministic fictional clinic sample records (4 owners, 3 veterinarians, 6 pets, 6 appointments, 6 vaccination records):
   ```powershell
   mysql -u root -p vetclinic_db < release/seed.sql
   ```
5. **`views.sql`** — Installs the 3 reporting views (`v_appointment_schedule`, `v_pet_owner_directory`, `v_veterinarian_workload`) with `SQL SECURITY DEFINER` (defaulting `DEFINER` to the installing maintainer account — no hardcoded `'root'@'localhost'`):
   ```powershell
   mysql -u root -p vetclinic_db < release/views.sql
   ```
6. **`access_control.sql`** *(substitute placeholders locally outside Git first!)* — Creates/grants least-privilege `'vetclinic_app'@'localhost'` (DML-only) and `'vetclinic_report'@'localhost'` (`SELECT` on views only):
   ```powershell
   # Replace <LOCAL_APP_PASSWORD> and <LOCAL_REPORT_PASSWORD> in memory or a temporary file outside Git before piping to mysql
   ```
7. **Provision BCrypt-hashed `clinic_user` accounts** on first startup (one-time) using `SEED_DEMO_USERS=true` and temporary local passwords via environment variables, then reset `SEED_DEMO_USERS=false`.

---

## 3. Optional Backup / Restore Identities

- **`backup_restore_setup.sql`** *(sanitized template)* — Provisions separate scoped `'vetclinic_backup'@'localhost'` (`SELECT`, `SHOW VIEW`, `LOCK TABLES` on source) and `'vetclinic_restore'@'localhost'` (schema DDL/DML/view restore on `vetclinic_restore_check` only) without granting backup administration to `'vetclinic_app'@'localhost'`.

---

## 4. Clean-Install Verification Query

```sql
SHOW FULL TABLES;
SELECT
  (SELECT COUNT(*) FROM owner) AS owners,
  (SELECT COUNT(*) FROM veterinarian) AS vets,
  (SELECT COUNT(*) FROM pet) AS pets,
  (SELECT COUNT(*) FROM appointment) AS appts,
  (SELECT COUNT(*) FROM vaccination_record) AS vaccines,
  (SELECT COUNT(*) FROM clinic_user) AS clinic_users;
SELECT * FROM v_veterinarian_workload ORDER BY veterinarian_id;
```
