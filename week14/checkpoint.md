# INFOMAN1 Week 14 — F2: CRUD and Reliable Transactions (Checkpoint)

**Course:** Information Management 1 (`INFOMAN1`)  
**Milestone:** F2 — CRUD and Reliable Transactions (Week 14)  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**INFOMAN1 Folder:** [`week14/`](https://github.com/geoxify/infoman1/tree/main/week14)  
**Linked WEBDEV2 Repository & Branch:** [`https://github.com/geoxify/webdev2/tree/week14`](https://github.com/geoxify/webdev2/tree/week14) (Spring Boot + Vanilla JS root application)

---

## 1. Prerequisite Scripts & Schema Continuity

No destructive DDL or Week 14 schema migration was required because the F1 InnoDB schema in [`../week13/schema.sql`](../week13/schema.sql) already defines all five normalized clinic tables (`owner`, `veterinarian`, `pet`, `appointment`, `vaccination_record`) with the exact constraints required for F2 transactions:
- **Execution Order (from F1):**
  1. [`../week13/schema.sql`](../week13/schema.sql) — creates `vetclinic_db` tables, `UNIQUE` keys (`uk_pet_microchip`, `uk_pet_vet_datetime`, `uk_pet_vaccine_date`), `FOREIGN KEY` rules (`ON DELETE RESTRICT` on `fk_pet_owner`, `fk_appointment_pet`, `fk_appointment_veterinarian`; `ON DELETE CASCADE` on `fk_vaccination_pet`), and `CHECK` constraints (`chk_appointment_status`, `chk_appointment_fee`, `chk_owner_phone`, `chk_pet_age`).
  2. [`../week13/seed.sql`](../week13/seed.sql) — seeds 4 owners, 3 veterinarians, 6 pets, 6 appointments, and 6 vaccination records.
  3. [`../week13/views.sql`](../week13/views.sql) — defines `v_appointment_schedule`, `v_pet_owner_directory`, and `v_veterinarian_workload`.
- **Week 14 Executable SQL Script (Disposable Database `vetclinic_test`):**
  ```powershell
  mysql -u <user> -p --table --force < infoman1\week14\transactions.sql
  ```
  Targets synthetic disposable rows (`MC-TX-W14-901`) in `vetclinic_test`—never runs failure experiments against real user data.

---

## 2. Two-Resource Application CRUD & Affected-Row / Delete Policy Summary

Implemented in `webdev2` (`week14` branch) and verified against MySQL `vetclinic_db` and `vetclinic_test`:

| Resource | Endpoints & Service Methods | PK Lookup & Affected-Row Handling | Delete Policy |
|---|---|---|---|
| **Pet** (`pet` table) | `POST /api/pets`, `GET /api/pets`, `GET /api/pets/{id}`, `PUT /api/pets/{id}`, `PATCH /api/pets/{id}`, `DELETE /api/pets/{id}` (`PetController`, `PetService`) | `findById(id)` returns `404` if missing; duplicate `microchip_number` throws `409`; Bean Validation + MySQL `CHECK`/`UNIQUE` enforce required fields | Checks `appointmentRepository.existsByPetId(id)` → **`409 Conflict`** if appointment history exists (`fk_appointment_pet ON DELETE RESTRICT`); otherwise deletes (`204 No Content`, cascading `vaccination_record` via `ON DELETE CASCADE`) |
| **Owner** (`owner` table) | `POST /api/owners`, `GET /api/owners`, `GET /api/owners/{id}`, `PUT /api/owners/{id}`, `PATCH /api/owners/{id}`, `DELETE /api/owners/{id}` (`OwnerController`, `OwnerService`) | `findById` / `findWithPetsById` returns `404` if missing; `first_name`, `last_name`, and `phone_number` (`>= 7` chars) validated in DTO, service, and `chk_owner_phone` | Checks `petRepository.existsByOwnerId(id)` → **`409 Conflict`** if owner has registered pets (`fk_pet_owner ON DELETE RESTRICT`); otherwise deletes (`204 No Content`) |

---

## 3. Requirement → Feature/File → Test/Evidence Matrix

| Req ID | Requirement / Milestone Criterion | Files / Code Path | Evidence & Expected vs. Actual Result |
|---|---|---|---|
| **REQ-1** | Persisted CRUD for two principal resources (`Pet` & `Owner`) with invalid/duplicate/missing checks | `OwnerController.java`, `OwnerService.java`, `PetController.java`, `PetService.java`, `GlobalExceptionHandler.java` | [`evidence/app_crud_and_workflow_sql.txt`](./evidence/app_crud_and_workflow_sql.txt) (Cases 1–6, 9b, 10), `Week14CrudAndTransactionTest`: `201`, `200`, `204`, `400`, `404`, `409` all verified in API + MySQL `vetclinic_db`. |
| **REQ-2** | Deliberate delete policy (`409` on referenced parent, no FK check bypass) | `OwnerService.deleteById`, `PetService.deleteById`, `GlobalExceptionHandler.handleDataIntegrityViolation` | `app_crud_and_workflow_sql.txt` Cases 6a & 7b: deleting owner with pet or pet with appointment returns `409 Conflict`; unreferenced deletes return `204`. |
| **REQ-3** | Successful atomic application workflow committing ≥2 related records | `AppointmentService.completeVisitWithVaccination` (`POST /api/appointments/{id}/complete-visit`) | `app_crud_and_workflow_sql.txt` Case 8a + `Week14CrudAndTransactionTest`: `appointment #9` updated (`COMPLETED`, `1100.00`) AND `vaccination_record #9` (`FVRCP Live`) committed together in `vetclinic_db`. |
| **REQ-4** | Controlled post-write failure leaving zero partial changes | `AppointmentService.completeVisitWithVaccination` (`markCompletedWithSurcharge` → `saveAndFlush` hits `uk_pet_vaccine_date`) | `app_crud_and_workflow_sql.txt` Case 8b (`appointment #10` stayed `SCHEDULED` at `650.00`, `vax_count` stayed `1`) + `transactions_and_savepoint.txt` Scenario 2 (`ERROR 1062` after `write1_changed_rows=1` rolled back). |
| **REQ-5** | Reproducible SQL commit, full rollback & savepoint demonstration | [`transactions.sql`](./transactions.sql) | [`evidence/transactions_and_savepoint.txt`](./evidence/transactions_and_savepoint.txt): Scenario 1 (`COMMIT`), Scenario 2 (`ERROR 1062` + `ROLLBACK`), Scenario 3 (`SAVEPOINT` + `ROLLBACK TO SAVEPOINT` keeps Mutation 1 while undoing Mutation 2, then final `ROLLBACK` undoes Mutation 1). |

---

## 4. Known Defects & Scope Notes

- **Least-privilege runtime account (`vetclinic_app`) in place:** Runtime `webdev2` connects to `vetclinic_db` as `vetclinic_app@localhost` (`SELECT, INSERT, UPDATE, DELETE` only—no DDL privileges), while formal `GRANT`/`REVOKE` verification tests and Spring Security user login/roles belong to Week 15 (F3).
- **Appointment hard-delete intentionally omitted:** Appointments use `PATCH /api/appointments/{id}/cancel` (`SCHEDULED` → `CANCELLED`) instead of `DELETE` to preserve clinic audit history.

---

## 5. Change Log

- **2026-12-06 (F2 SQL & Transaction Artifacts):** Created [`transactions.sql`](./transactions.sql) covering atomic commit, post-write `ERROR 1062` rollback, and `SAVEPOINT` vs. full `ROLLBACK`, and captured [`evidence/transactions_and_savepoint.txt`](./evidence/transactions_and_savepoint.txt).
- **2026-12-06 (F2 Application Integration & Verification):** Linked `webdev2` `week14` two-resource CRUD and `AppointmentService.completeVisitWithVaccination` / `bookAppointment`; executed 51/51 JUnit tests (`Week14CrudAndTransactionTest`) and live API-to-MySQL `vetclinic_db` verification in [`evidence/app_crud_and_workflow_sql.txt`](./evidence/app_crud_and_workflow_sql.txt).
