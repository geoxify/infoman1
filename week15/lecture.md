# INFOMAN1 Week 15 — F3: Database Accounts and Least Privilege (Lecture)

**Course:** Information Management 1 (`INFOMAN1`)  
**Milestone:** F3 — Database Accounts and Least Privilege (Week 15)  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**INFOMAN1 Folder:** [`week15/`](https://github.com/geoxify/infoman1/tree/main/week15)  
**Linked WEBDEV2 Branch:** [`https://github.com/geoxify/webdev2/tree/week15`](https://github.com/geoxify/webdev2/tree/week15)

---

## 1. Database Identities vs. Application End Users

A critical architectural boundary separates **MySQL server identities** from **application end users**:

| Layer | Identity Mechanism | Purpose | What Happens If Conflated |
|---|---|---|---|
| **Schema Maintainer** (`root@localhost`) | MySQL server admin account | Creates/migrates `vetclinic_db` tables, constraints, views, and `clinic_user` (`schema.sql`, `views.sql`, `auth_schema.sql`) and manages `CREATE USER`/`GRANT`/`REVOKE`. | Running the Spring Boot backend as `root` gives any SQL injection or application bug full DDL, user-admin, and cross-database destruction rights. |
| **Application Runtime Account** (`'vetclinic_app'@'localhost'`) | Single backend datasource identity (`DB_USERNAME`) | Used exclusively by Spring Boot (`HikariDataSource`) to run parameterized JPA/SQL queries (`SELECT`, `INSERT`, `UPDATE`, `DELETE`) on `vetclinic_db.*`. | Giving `vetclinic_app` `CREATE`/`ALTER`/`DROP` allows an ORM misconfiguration or compromised runtime process to alter constraints or drop views. |
| **Read-Only Reporting Account** (`'vetclinic_report'@'localhost'`) | Dedicated MySQL reporting identity | Permitted solely to run `SELECT` on the three approved SQL views (`v_appointment_schedule`, `v_pet_owner_directory`, `v_veterinarian_workload`). | Granting `SELECT ON vetclinic_db.*` would expose `clinic_user.password_hash` and raw base tables directly. |
| **Application End Users** (`clinic_manager`, `clinic_reader`, `owner_carlos`) | Rows in `vetclinic_db.clinic_user` (BCrypt-hashed passwords + `role` + `owner_id`) | Authenticated by Spring Security over `HttpSession` + CSRF; authorized per endpoint and object ownership (`ROLE_MANAGER`, `ROLE_READER`, `ROLE_OWNER`). | Creating one MySQL account per clinic customer/staff member fails to scale connection pooling and leaks database administration concerns into business workflows. Conversely, hiding a Delete button in HTML/JS is neither database security nor backend authorization. |

**Why both layers matter:** MySQL privileges bound what the backend connection (`vetclinic_app@localhost`) can execute against the database engine (preventing unauthorized DDL, `DROP`, or `GRANT`), while Spring Security roles and `ClinicAccessGuard` bound what each logged-in human user can read or mutate through the REST API. Never ship `DB_PASSWORD` or admin credentials to `config.js` or browser JavaScript.

---

## 2. Least-Privilege Permission Matrix & Host Restriction

| Object (`vetclinic_db` / Test DB) | `'root'@'localhost'` (Maintainer) | `'vetclinic_app'@'localhost'` (Runtime) | `'vetclinic_report'@'localhost'` (Reporting) |
|---|---|---|---|
| `vetclinic_db.owner` | ALL + GRANT | `SELECT, INSERT, UPDATE, DELETE` | **NONE** (Denied `ERROR 1142`) |
| `vetclinic_db.pet` | ALL + GRANT | `SELECT, INSERT, UPDATE, DELETE` | **NONE** |
| `vetclinic_db.veterinarian` | ALL + GRANT | `SELECT, INSERT, UPDATE, DELETE` | **NONE** |
| `vetclinic_db.appointment` | ALL + GRANT | `SELECT, INSERT, UPDATE, DELETE` | **NONE** |
| `vetclinic_db.vaccination_record` | ALL + GRANT | `SELECT, INSERT, UPDATE, DELETE` | **NONE** |
| `vetclinic_db.clinic_user` | ALL + GRANT | `SELECT, INSERT, UPDATE, DELETE` | **NONE** (Protects `password_hash`) |
| `vetclinic_db.v_appointment_schedule` | ALL + `SHOW VIEW` | `SELECT` (no `SHOW VIEW` / `CREATE VIEW`) | **`SELECT` ONLY** (`UPDATE`/`DELETE` denied) |
| `vetclinic_db.v_pet_owner_directory` | ALL + `SHOW VIEW` | `SELECT` | **`SELECT` ONLY** |
| `vetclinic_db.v_veterinarian_workload` | ALL + `SHOW VIEW` | `SELECT` | **`SELECT` ONLY** |
| DDL (`CREATE`, `ALTER`, `DROP`) on `vetclinic_db` | **ALLOWED** | **DENIED (`ERROR 1142`)** | **DENIED (`ERROR 1142`)** |
| `vetclinic_priv_test.*` (disposable DDL test DB) | ALL | `SELECT, INSERT, UPDATE, DELETE` (DDL **DENIED**) | **NONE** |
| `vetclinic_test.*` (automated JUnit suite DB) | ALL | `ALL PRIVILEGES` (test-only isolation) | **NONE** |

### Rationale for Host Scope (`'localhost'` vs. `'%'`)
MySQL authenticates accounts by the exact `(user, host)` pair: `'vetclinic_app'@'localhost'` and `'vetclinic_app'@'%'` are **distinct identities** with independent password and privilege records. Because the Spring Boot backend and local reporting client connect over the local host loopback/socket on the same machine, restricting both accounts to `'localhost'` prevents remote network hosts from authenticating with runtime or reporting credentials even if TCP port `3306` is exposed on a LAN interface.

### Rationale for Separating Migration Ownership from Runtime Execution
Schema creation (`week13/schema.sql`, `week13/views.sql`, `week15/auth_schema.sql`) runs once under the maintainer (`root@localhost`), whereas the running Spring Boot server connects as `'vetclinic_app'@'localhost'` with `spring.jpa.hibernate.ddl-auto=none`. Keeping DDL outside runtime prevents Hibernate from silently rewriting `CHECK` constraints or failing startup due to missing `CREATE`/`ALTER` grants.

---

## 3. View Security Context (`DEFINER` vs. `INVOKER`) and `GRANT`/`REVOKE` Reasoning

Inspecting `SHOW CREATE VIEW` on all three views in `vetclinic_db` confirms:
- `DEFINER='root'@'localhost' SQL SECURITY DEFINER` on `v_appointment_schedule`, `v_pet_owner_directory`, and `v_veterinarian_workload`.

**Why `DEFINER` security matters here:**
1. Because the views were created by the maintainer (`root@localhost`) with `SQL SECURITY DEFINER`, MySQL evaluates underlying base-table access (`appointment`, `pet`, `owner`, `veterinarian`, `vaccination_record`) using the **definer's** privileges when `'vetclinic_report'@'localhost'` executes `SELECT * FROM vetclinic_db.v_appointment_schedule`.
2. Consequently, `'vetclinic_report'@'localhost'` can read curated, joined reporting columns **without** having `SELECT` on any base table (verified by `ERROR 1142: SELECT command denied ... for table 'owner'`) and **without** access to `clinic_user.password_hash`.
3. If the views instead used `SQL SECURITY INVOKER`, MySQL would check the *caller's* (`vetclinic_report`) privileges on every underlying base table, forcing us either to grant broad base-table `SELECT` (defeating the isolation) or fail the report query.
4. Notice also that granting `SELECT` on `v_appointment_schedule` does **not** grant write capability: `UPDATE v_appointment_schedule ...` as `vetclinic_report` is immediately rejected (`ERROR 1142: UPDATE command denied`).
5. **`REVOKE` verification:** Executing `REVOKE SELECT ON vetclinic_db.v_appointment_schedule FROM 'vetclinic_report'@'localhost'` immediately removed the view privilege (confirmed via `SHOW GRANTS`), causing a newly reconnected `vetclinic_report` session to fail with `ERROR 1142 (42000): SELECT command denied ... for table 'v_appointment_schedule'` while `v_veterinarian_workload` remained readable. Restoring only `GRANT SELECT ON vetclinic_db.v_appointment_schedule` restored the report query without leaking base-table access.

---

## 4. Real Privilege/Configuration Diagnosis

- **Observed Symptom:** Starting the Spring Boot application against `vetclinic_db` as `'vetclinic_app'@'localhost'` with Hibernate auto-DDL enabled (`--spring.jpa.hibernate.ddl-auto=update`) triggers DDL statements against missing legacy lab tables (`app_users`, `courses`, `departments`, `employees`, `enrollments`, `students`, `user_profiles`) and fails with MySQL `SQLSyntaxErrorException`: `CREATE command denied to user 'vetclinic_app'@'localhost' for table '...'` (recorded in [`evidence/ddl_auto_update_diagnosis.txt`](./evidence/ddl_auto_update_diagnosis.txt)).
- **Root Cause:** Hibernate's `ddl-auto=update` inspects all `@Entity` classes on the classpath and attempts runtime `CREATE TABLE` / `ALTER TABLE` statements using the runtime datasource account (`vetclinic_app`), which intentionally lacks DDL privileges under least privilege. Furthermore, `vetclinic_db` is strictly owned by `infoman1/week13/schema.sql` and `infoman1/week15/auth_schema.sql` (while legacy Week 8–9 lab entities remain in the codebase solely for `vetclinic_test` JUnit tests).
- **Resolution & Secure Configuration:**
  1. Keep all DDL ownership with the maintainer (`root@localhost`) via `schema.sql` and `auth_schema.sql`, never widening `vetclinic_app` to `ALL PRIVILEGES` on `vetclinic_db`.
  2. Set `spring.jpa.hibernate.ddl-auto=none` in `webdev2/src/main/resources/application.properties` so runtime startup never emits `CREATE`/`ALTER`/`DROP` statements.
  3. Supply runtime `DB_USERNAME` / `DB_PASSWORD` and opt-in demo account passwords exclusively via OS environment variables or gitignored `application-local.properties`, keeping placeholders in `application.properties` and zero credentials in `config.js` or Git history.
