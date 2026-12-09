# INFOMAN1 Week 18 — Final Technical Defense (`lecture.md`)

**Course:** Information Management 1 (`INFOMAN1`)  
**Assessment:** Week 18 Final Examination — Complete Project and Recorded Defense  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**INFOMAN1 Final Folder:** [`https://github.com/geoxify/infoman1/tree/main/week18`](https://github.com/geoxify/infoman1/tree/main/week18)  
**Linked WEBDEV2 Final Branch:** [`https://github.com/geoxify/webdev2/tree/finals`](https://github.com/geoxify/webdev2/tree/finals)  
**Walkthrough Timestamp Reference:** See [`submission.md`](./submission.md) & [`walkthrough_script.md`](./walkthrough_script.md)

---

## 1. Problem, Relational Design & Normalization Defense

### 1.1 Domain & Requirements Traceability
The **Paws & Care Veterinary Clinic Management System** tracks pet owners, registered pets, licensed veterinarians, scheduled/completed/cancelled appointments, administered vaccinations, and authenticated portal staff across **5 core InnoDB domain tables** (`owner`, `veterinarian`, `pet`, `appointment`, `vaccination_record`) plus **1 authentication table** (`clinic_user`, migration `001` in [`release/auth_schema.sql`](./release/auth_schema.sql)).

### 1.2 Entity-Relationship Model & Cardinalities

```mermaid
erDiagram
    OWNER |o--o{ PET : "owns (0..1:N, owner_id nullable, ON DELETE RESTRICT)"
    PET ||--o{ VACCINATION_RECORD : "receives (1:N, ON DELETE CASCADE)"
    PET ||--o{ APPOINTMENT : "books (1:N, ON DELETE RESTRICT)"
    VETERINARIAN ||--o{ APPOINTMENT : "attends (1:N, ON DELETE RESTRICT)"
    OWNER |o--o{ CLINIC_USER : "links portal account (0..1:N, ON DELETE SET NULL)"
```

### 1.3 Keys, Functional Dependencies, Normalization (3NF) & Deletion Policies
- **Functional Dependencies & 3NF Separation:**
  1. `owner.id -> first_name, last_name, phone_number`
  2. `veterinarian.id -> first_name, last_name, specialization, license_number` (with candidate key `license_number`, `uk_veterinarian_license`)
  3. `pet.id -> microchip_number, name, species, breed, age, owner_id` (with candidate key `microchip_number`, `uk_pet_microchip`)
  4. `appointment.id -> pet_id, veterinarian_id, appointment_date, reason_for_visit, status, consultation_fee` (with composite candidate key `(pet_id, veterinarian_id, appointment_date)`, `uk_pet_vet_datetime`)
  5. `vaccination_record.id -> pet_id, vaccine_name, vaccination_date` (with composite candidate key `(pet_id, vaccine_name, vaccination_date)`, `uk_pet_vaccine_date`)
- **Anomalies Prevented:**
  - *Update Anomaly:* Updating an owner's phone number modifies one row in `owner`, never multiple rows across `pet` or `appointment`.
  - *Insert Anomaly:* New owners and veterinarians can be registered before any pet or appointment exists.
  - *Delete Anomaly:* Deleting an unbooked pet or cancelling an appointment never erases the owner or veterinarian directory.
- **Deliberate Deletion Policies ([`release/schema.sql`](./release/schema.sql)):**
  - `fk_pet_owner`, `fk_appointment_pet`, and `fk_appointment_veterinarian` enforce `ON DELETE RESTRICT`, preventing accidental deletion of owners with pets or pets/veterinarians with appointment history (`409 Conflict` in the API).
  - `fk_vaccination_pet` uses `ON DELETE CASCADE` so deleting an unbooked pet (`0` appointments) cleans up dependent vaccination rows atomically.

---

## 2. SQL / View / Report Interpretation

Three reporting views are defined in [`release/views.sql`](./release/views.sql):
1. **`v_appointment_schedule`:** Joins `appointment` → `pet` → `veterinarian` and `LEFT JOIN owner` (because `pet.owner_id` is nullable, ensuring unowned clinic pets' appointments are never silently dropped).
2. **`v_pet_owner_directory`:** Pre-aggregates `appointment` and `vaccination_record` in separate derived subqueries before joining to `pet` and `owner`, preventing Cartesian row multiplication when a pet has multiple appointments and multiple vaccinations.
3. **`v_veterinarian_workload`:** Uses `FROM veterinarian v LEFT JOIN appointment a ON a.veterinarian_id = v.id` with `GROUP BY v.id, v.first_name, v.last_name, v.specialization, v.license_number`:
   - `COUNT(a.id)` instead of `COUNT(*)` ensures a veterinarian with zero appointments reports `total_appointments = 0` rather than `1` on the NULL-padded outer-join row.
   - `SUM(CASE WHEN a.status <> 'CANCELLED' THEN a.consultation_fee ELSE 0.00 END)` wrapped in `COALESCE(..., 0.00)` excludes cancelled visits from revenue while preserving zero-appointment veterinarians (putting `a.status <> 'CANCELLED'` in `WHERE` would convert the `LEFT JOIN` into an effective `INNER JOIN` and drop zero-appointment vets).
   - Because MySQL views evaluate the stored `SELECT` dynamically rather than copying a table, updating or completing an appointment immediately updates all three views with zero view recreation.

---

## 3. Transaction and Concurrency Reasoning

### 3.1 Real Application Transaction Boundary & ACID
- **Multi-Record Business Workflow:** `AppointmentService.completeVisitWithVaccination` (`POST /api/appointments/{id}/complete-visit`) transitions a `SCHEDULED` appointment to `COMPLETED` (`+350.00` fee) **and** inserts a `vaccination_record` inside one Spring `@Transactional` boundary on a single InnoDB JDBC connection (`release/transactions_and_savepoint.sql` demonstrates the identical SQL lifecycle).
- **Post-Write Failure Proof:** When Write 1 (`UPDATE appointment ...`) modifies `1` row inside the uncommitted transaction and Write 2 (`INSERT INTO vaccination_record ...`) violates `uk_pet_vaccine_date` (`ERROR 1062`), the uncaught `DataIntegrityViolationException` triggers `ROLLBACK` across the entire boundary — leaving `appointment` at `SCHEDULED` and its original `consultation_fee`.
- **ACID Summary:** Single-connection `@Transactional` guarantees **Atomicity**; `CHECK`/`UNIQUE`/`FK` constraints + server-computed fees guarantee **Consistency**; InnoDB `REPEATABLE_READ` + `SELECT ... FOR UPDATE` guarantee **Isolation**; InnoDB redo-logged `COMMIT` guarantees **Durability**.

### 3.2 `SAVEPOINT` Partial Rollback vs. Full `ROLLBACK`
In [`release/transactions_and_savepoint.sql`](./release/transactions_and_savepoint.sql) Scenario 3:
1. Mutation 1 updates `appointment` (`COMPLETED`, `+350.00`) before `SAVEPOINT after_appointment_update;`.
2. Mutation 2 inserts `'Savepoint Test Vaccine'` after the savepoint.
3. `ROLLBACK TO SAVEPOINT after_appointment_update;` undoes **only** Mutation 2 while keeping Mutation 1 inside the still-open transaction (it does **not** commit Mutation 1).
4. Final `ROLLBACK;` closes the transaction and undoes Mutation 1 as well, returning `appointment` to `SCHEDULED`.
- Never mix DDL (`CREATE`/`ALTER`/`DROP`) inside runtime transactions because MySQL DDL triggers an implicit `COMMIT`.

### 3.3 Concurrency Protection
- `completeVisitWithVaccination` acquires `SELECT ... FOR UPDATE` (`findByIdForUpdate`) **and** uses a conditional `UPDATE ... WHERE id = :id AND status = 'SCHEDULED'` checking `ROW_COUNT() = 1`, preventing two concurrent staff sessions from double-completing and double-billing the same appointment.
- `bookAppointment` locks the `Veterinarian` row (`findByIdForUpdate`) while verifying slot uniqueness and the daily cap (`MAX_DAILY_SCHEDULED_PER_VET = 5`).

---

## 4. Privilege, Integration and Recovery Rationale

### 4.1 Identity Separation & Least Privilege
| Identity | Scope | Privileges | Why Isolated |
|---|---|---|---|
| `'root'@'localhost'` | Maintainer only | Full DDL/DML/grants | Installs `release/*.sql`; never used by runtime app |
| `'vetclinic_app'@'localhost'` | Spring Boot runtime (`DB_USERNAME`) | `SELECT, INSERT, UPDATE, DELETE` on `vetclinic_db.*` (plus identical DML-only rehearsal schemas `vetclinic_clean_check`, `vetclinic_priv_test`, `vetclinic_restore_check`); separate disposable `vetclinic_test.*` JUnit database only when running local Maven tests | Zero DDL on `vetclinic_db` (`CREATE`/`ALTER`/`DROP` → `ERROR 1142` in `evidence/access_control_verification.txt`); paired with `spring.jpa.hibernate.ddl-auto=none` (preferred over `validate` on `vetclinic_db` because the cumulative `webdev2` repository still carries earlier Week 7–9 lab `@Entity` classes used by the regression suite on disposable `vetclinic_test`) |
| `'vetclinic_report'@'localhost'` | Read-only SQL reporting | `SELECT` on the 3 views only | Zero base-table `SELECT` (`clinic_user.password_hash` hidden) and zero write grants (`UPDATE` on view → `ERROR 1142`) |
| `'vetclinic_backup'@'localhost'` | Logical dump only | `SELECT, SHOW VIEW, LOCK TABLES` on `vetclinic_db.*` | Prevents `vetclinic_app` from holding dump/lock administration |
| `'vetclinic_restore'@'localhost'` | Restore target only | Schema/data/view restore on `vetclinic_restore_check.*` only | Prevents accidental overwrite of live `vetclinic_db` |
| `clinic_user` rows | End users (`ROLE_MANAGER`, `ROLE_READER`, `ROLE_OWNER`) | Enforced by Spring Security + `BCrypt(12)` + CSRF | Database accounts govern engine privileges; app users govern human workflow permissions |

- **Host Binding (`'localhost'`):** Restricts all runtime/reporting/backup accounts to local host connections rather than `'%'` wildcards.
- **View Security (`SQL SECURITY DEFINER` without hardcoded `root`):** Stripping `DEFINER='root'@'localhost'` in [`release/views.sql`](./release/views.sql) lets the authorized schema installer/restore account own the view while still allowing `'vetclinic_report'@'localhost'` to read aggregated views without base-table grants.
- **`REVOKE` Verification:** Revoking `SELECT` on `v_appointment_schedule` from `vetclinic_report` immediately triggers `ERROR 1142` on reconnect while leaving `v_veterinarian_workload` readable until re-granted.

### 4.2 Safe Setup, Backup Consistency & Restore Checks
- Logical dumps via `mysqldump --no-tablespaces --set-gtid-purged=OFF --skip-add-locks` avoid global GTID/tablespace privileges while capturing consistent InnoDB tables during frozen DDL windows (and note MySQL `26.7.0` `--single-transaction` requires `FLUSH_TABLES` if not table-locked).
- Restoring strictly into a **new empty target** (`vetclinic_restore_check`), stripping source `DEFINER='root'@'localhost'`, re-applying `access_control.sql` grants (since single-DB dumps exclude `mysql.*` system tables), and verifying row counts, view output, constraints, `ERROR 1142` DDL denial, and a packaged Spring Boot instance (`--spring.profiles.active=release`) proves end-to-end recoverability.

---

## 5. Individual Contribution & Actual Defect Diagnoses

- **Individual Contribution:** Solo developer (Geoff Benedict P. Cariño) responsible for all relational modeling, SQL scripts, view/privilege engineering, Spring Boot API/security, Vanilla JS UI, test suites, and backup/restore verification.
- **Key Defect Diagnoses:**
  1. **Hibernate `ddl-auto=update` Startup Crash (`week15`):** Running Spring Boot as `'vetclinic_app'@'localhost'` with `ddl-auto=update` triggered `ERROR 1142: CREATE command denied` on legacy lab entity tables. Fixed by setting `spring.jpa.hibernate.ddl-auto=none` and keeping DDL ownership strictly in `infoman1` release SQL.
  2. **Test Schema Drift & Cascade Parity (`week16` `DEF-2`):** `vetclinic_test` created by Hibernate lacked all 12 `CHECK` constraints, 3 views, and `ON DELETE CASCADE` on `fk_vaccination_pet`, causing whitespace microchips (`'  A  '`) to persist in tests and pet cascade deletes to fail `409`. Fixed via `test_schema_sync.sql`, `CascadeType.REMOVE` on `Pet.vaccinationRecords`, and trimmed DTO `@Pattern` validation (`DEF-1`).
  3. **Restore `DEFINER` & Bundled `application-local.properties` (`week17`):** Raw `mysqldump` embedded `DEFINER='root'@'localhost'` (failing `ERROR 1227` under `vetclinic_restore`), and `pom.xml` previously packaged `application-local.properties` inside the JAR (overriding `vetclinic_restore_check` target URLs). Stripping hardcoded view `DEFINER` and excluding `application-local.properties` in `pom.xml` resolved both.
