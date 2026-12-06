# INFOMAN1 Week 15 — F3: Database Accounts and Least Privilege (Checkpoint)

**Course:** Information Management 1 (`INFOMAN1`)  
**Milestone:** F3 — Database Accounts and Least Privilege (Week 15)  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**INFOMAN1 Folder:** [`week15/`](https://github.com/geoxify/infoman1/tree/main/week15)  
**Linked WEBDEV2 Repository & Branch:** [`https://github.com/geoxify/webdev2/tree/week15`](https://github.com/geoxify/webdev2/tree/week15) (Spring Boot + Vanilla JS root application)

---

## 1. Prerequisite SQL Scripts, Execution Order & Schema Ownership

- **Schema Maintainer (`root@localhost`):** Owns all DDL and privilege grants/revocations. Never configured in `webdev2` runtime `application.properties`.
- **Execution Order (Cumulative from F1 → F3):**
  1. [`../week13/schema.sql`](../week13/schema.sql) — creates `vetclinic_db` and the 5 normalized clinic tables (`owner`, `veterinarian`, `pet`, `appointment`, `vaccination_record`).
  2. [`../week13/seed.sql`](../week13/seed.sql) — deterministic fictional clinic baseline rows.
  3. [`../week13/views.sql`](../week13/views.sql) — creates `v_appointment_schedule`, `v_pet_owner_directory`, and `v_veterinarian_workload` (`DEFINER='root'@'localhost' SQL SECURITY DEFINER`).
  4. [`./auth_schema.sql`](./auth_schema.sql) — additive Week 15 DDL creating `clinic_user` (`password_hash` for BCrypt, `role` `CHECK`, optional `owner_id` FK).
  5. [`./access_control.sql`](./access_control.sql) — sanitized template (`<LOCAL_APP_PASSWORD>`, `<LOCAL_REPORT_PASSWORD>`) creating/granting `'vetclinic_app'@'localhost'`, `'vetclinic_report'@'localhost'`, and disposable `vetclinic_priv_test` (substitute tokens locally outside Git before piping to `mysql -u root -p`).

---

## 2. Runtime Configuration Variable Names (No Secrets Committed)

In `webdev2/src/main/resources/application.properties` (overridden locally via OS environment variables or gitignored `application-local.properties`):

| Variable / Property | Default Placeholder | Purpose |
|---|---|---|
| `DB_URL` (`spring.datasource.url`) | `jdbc:mysql://localhost:3306/vetclinic_db` | Target MySQL schema |
| `DB_USERNAME` (`spring.datasource.username`) | `vetclinic_app` | Restricted runtime MySQL identity (never `root`) |
| `DB_PASSWORD` (`spring.datasource.password`) | `your_mysql_password` | Runtime DB password (real value kept out of Git) |
| `spring.jpa.hibernate.ddl-auto` | `none` | Prevents runtime ORM DDL (`CREATE`/`ALTER`/`DROP`) |
| `SEED_DEMO_USERS` (`app.seed.users.enabled`) | `false` | Opt-in local `ClinicUserSeeder` flag |
| `DEMO_MANAGER_PASSWORD`, `DEMO_READER_PASSWORD`, `DEMO_OWNER_PASSWORD` | *(empty)* | Local-only raw passwords hashed via `BCryptPasswordEncoder(12)` on startup |

---

## 3. Allowed & Denied Operations Verification Matrix

| Test ID | Session Identity (`USER()` / `CURRENT_USER()`) | Operation & Target | Expected Result | Actual Result & Evidence |
|---|---|---|---|---|
| **DB-1** | `root@localhost` | Inspect `SHOW GRANTS` & `SHOW CREATE VIEW` | Grants match least privilege; views use `SQL SECURITY DEFINER` | Confirmed `vetclinic_app@localhost` DML-only on `vetclinic_db` & `vetclinic_priv_test`; `vetclinic_report@localhost` `SELECT`-only on 3 views; all 3 views `SQL SECURITY DEFINER` ([`admin_provision_and_views.txt`](./evidence/admin_provision_and_views.txt)) |
| **DB-2** | `vetclinic_app@localhost` (Spring Boot runtime) | Authenticated `POST /api/pets`, `PATCH /api/pets/{id}`, `DELETE /api/pets/{id}` via `webdev2` | App CRUD succeeds against `vetclinic_db` without `root` | `201 Created`, MySQL `SELECT` verified row, `200 OK` patch, `204 No Content` delete ([`runtime_app_crud.txt`](./evidence/runtime_app_crud.txt)) |
| **DB-3** | `vetclinic_app@localhost` | DML (`INSERT`/`SELECT`/`DELETE`) then `CREATE TABLE` in disposable `vetclinic_priv_test` & `vetclinic_db` | DML succeeds; unauthorized DDL denied | DML succeeded; `CREATE TABLE` denied with `ERROR 1142 (42000): CREATE command denied to user 'vetclinic_app'@'localhost'` ([`runtime_identity_and_ddl_denial.txt`](./evidence/runtime_identity_and_ddl_denial.txt)) |
| **DB-4** | `vetclinic_app@localhost` (diagnosis check) | Start `webdev2` with `--spring.jpa.hibernate.ddl-auto=update` | Hibernate DDL fails on `CREATE TABLE` | Confirmed `CREATE command denied to user 'vetclinic_app'@'localhost'` ([`ddl_auto_update_diagnosis.txt`](./evidence/ddl_auto_update_diagnosis.txt)) |
| **DB-5** | `vetclinic_report@localhost` | `SELECT` on `v_appointment_schedule` & `v_veterinarian_workload`; `SELECT`/`INSERT` on `owner`; `UPDATE` on view | View reads succeed; base-table read/write & view write denied | View `SELECT` returned 6 schedule rows & 3 vet workload rows; base-table `SELECT`/`INSERT` and view `UPDATE` all failed with `ERROR 1142 (42000)` ([`report_revoke_restore.txt`](./evidence/report_revoke_restore.txt)) |
| **DB-6** | `root@localhost` → reconnected `vetclinic_report@localhost` | `REVOKE SELECT ON vetclinic_db.v_appointment_schedule` then reconnect and query | Formerly allowed view `SELECT` is now denied; other views unaffected | Reconnected `vetclinic_report` received `ERROR 1142 (42000): SELECT command denied ... for table 'v_appointment_schedule'` while `v_veterinarian_workload` still worked ([`report_revoke_restore.txt`](./evidence/report_revoke_restore.txt)) |
| **DB-7** | `root@localhost` → reconnected `vetclinic_report@localhost` | Restore `GRANT SELECT ON vetclinic_db.v_appointment_schedule` then reconnect and query | Restored `SELECT` succeeds; base-table access stays denied | Reconnected `vetclinic_report` read all 6 rows from `v_appointment_schedule` again ([`report_revoke_restore.txt`](./evidence/report_revoke_restore.txt)) |

---

## 4. Known Defects & Scope Notes

- **`vetclinic_test` automated test database privileges:** `vetclinic_app@localhost` retains `ALL PRIVILEGES` solely on the separate JUnit test database `vetclinic_test` (populated by `src/test/resources/application.properties` with `ddl-auto=update`), whereas `vetclinic_db` and disposable `vetclinic_priv_test` strictly enforce DML-only (`SELECT, INSERT, UPDATE, DELETE`) without DDL.
- **No secrets in repository:** Real passwords are kept only in local gitignored `application-local.properties` and ephemeral memory during provisioning; `access_control.sql` and `auth_schema.sql` contain placeholders only.

---

## 5. Change Log

- **2026-12-06 (F3 Schema & Access Control):** Created [`auth_schema.sql`](./auth_schema.sql) (`clinic_user` table for BCrypt application accounts) and sanitized [`access_control.sql`](./access_control.sql) template for `'vetclinic_app'@'localhost'` and `'vetclinic_report'@'localhost'`.
- **2026-12-06 (F3 Privilege & Revoke/Restore Evidence):** Captured fresh-session identity checks, runtime DDL denial (`vetclinic_priv_test` & `vetclinic_db`), `vetclinic_app` CRUD proof, `ddl-auto=update` diagnosis, and `vetclinic_report` read/deny/`REVOKE`/restore verification in `evidence/`.
- **2026-12-06 (Linked WEBDEV2 F3):** Cross-referenced `webdev2` `week15` branch (Spring Security session auth, BCrypt, CSRF, `ROLE_MANAGER`/`ROLE_READER`/`ROLE_OWNER`).
