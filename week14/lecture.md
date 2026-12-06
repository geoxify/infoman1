# INFOMAN1 Week 14 — F2: CRUD and Reliable Transactions (Lecture)

**Course:** Information Management 1 (`INFOMAN1`)  
**Milestone:** F2 — CRUD and Reliable Transactions (Week 14)  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**Domain:** Paws & Care Veterinary Clinic Management System (Dual-Course Shared System)  
**Linked WEBDEV2 Branch:** [`week14`](https://github.com/geoxify/webdev2/tree/week14)  
**Prerequisite Schema Scripts:** [`../week13/schema.sql`](../week13/schema.sql), [`../week13/seed.sql`](../week13/seed.sql), [`../week13/views.sql`](../week13/views.sql)

---

## 1. Business Invariant & Transaction Boundary

### 1.1 Selected Multi-Record Business Workflow
We implement **Complete Scheduled Visit & Record Administered Vaccination** (`AppointmentService.completeVisitWithVaccination` exposed at `POST /api/appointments/{id}/complete-visit`), paired with **Book Clinic Appointment** (`POST /api/appointments/book`) and **Cancel Scheduled Appointment** (`PATCH /api/appointments/{id}/cancel`).

### 1.2 Formal Business Invariant
> *An `appointment` row may transition from `SCHEDULED` to `COMPLETED` with the server-owned vaccination administration surcharge (`+350.00`) **if and only if** a matching `vaccination_record` row is persisted for that `pet_id` inside the same database transaction. A `COMPLETED` or `CANCELLED` appointment must never be completed again, and any post-write constraint failure (such as a duplicate `(pet_id, vaccine_name, vaccination_date)` violating `uk_pet_vaccine_date`) must roll back the appointment status and fee update so neither table retains partial state.*

### 1.3 Transaction Start, Commit & Rollback Points
- **Start:** `@Transactional` on `AppointmentService.completeVisitWithVaccination` (or `START TRANSACTION;` in [`transactions.sql`](./transactions.sql)) disables autocommit on a single InnoDB JDBC connection and acquires an exclusive row lock via `SELECT ... FROM appointment WHERE id = :id FOR UPDATE`.
- **Write 1 (Conditional Update):** `UPDATE appointment SET status = 'COMPLETED', consultation_fee = consultation_fee + 350.00 WHERE id = :id AND status = 'SCHEDULED'`, followed by verifying `changedRows == 1` (`ROW_COUNT() = 1`).
- **Write 2 (Child Insert):** `INSERT INTO vaccination_record (pet_id, vaccine_name, vaccination_date) VALUES (...)` (`saveAndFlush`).
- **Success Commit Point:** Only after Write 1 reports `1` changed row AND Write 2 flushes without violating `uk_pet_vaccine_date` or `chk_vaccine_name` does Spring/MySQL execute `COMMIT`, making both changes durable and visible to other connections simultaneously.
- **Failure Rollback Point:** If Write 2 fails after Write 1 already ran (verified in [`evidence/transactions_and_savepoint.txt`](./evidence/transactions_and_savepoint.txt) with `ERROR 1062` and in [`evidence/app_crud_and_workflow_sql.txt`](./evidence/app_crud_and_workflow_sql.txt) Case 8b), the uncaught `DataIntegrityViolationException` (`RuntimeException`) exits `@Transactional`, causing `ROLLBACK` so `appointment` reverts to `SCHEDULED` with its original `consultation_fee`.

---

## 2. ACID Properties in Our Actual Implementation

| ACID Property | How It Is Achieved in `vetclinic_db` + `webdev2` |
|---|---|
| **Atomicity** | All repository writes inside `AppointmentService.completeVisitWithVaccination()` share one `@Transactional` boundary over one MySQL InnoDB connection. Either both `appointment` (`UPDATE`) and `vaccination_record` (`INSERT`) commit together, or an uncaught `RuntimeException` rolls back Write 1 completely (`Case 8b`: `appointment #10` stayed `SCHEDULED` at `650.00` when Write 2 threw `ERROR 1062`). |
| **Consistency** | Application invariants (`status == 'SCHEDULED'`, server-computed `+350.00` surcharge) work together with MySQL `InnoDB` constraints (`chk_appointment_status`, `chk_appointment_fee`, `chk_vaccine_name`, `fk_appointment_pet`, `fk_vaccination_pet`, and `uk_pet_vaccine_date`) so committed rows never represent a billed-but-unvaccinated or duplicate-vaccine state. |
| **Isolation** | `findByIdForUpdate` (`SELECT ... FOR UPDATE`) and `bookAppointment`'s `veterinarianRepository.findByIdForUpdate` hold InnoDB row locks until `COMMIT`/`ROLLBACK` under MySQL's `REPEATABLE_READ` isolation level, preventing concurrent sessions from reading stale `SCHEDULED` status or double-booking the same veterinarian time slot. |
| **Durability** | Once `COMMIT` succeeds (`Case 8a`: `appointment #9` = `COMPLETED`, `1100.00`, `vaccination_record #9` = `FVRCP Live`), InnoDB's redo log flushes committed pages to disk so rows survive process/server restarts, as confirmed by fresh queries from a separate `mysql` client connection. |

---

## 3. Full Rollback vs. Savepoint Rollback

In [`transactions.sql`](./transactions.sql) Scenario 3 (output in [`evidence/transactions_and_savepoint.txt`](./evidence/transactions_and_savepoint.txt)):
1. **Mutation 1 (before savepoint):** `UPDATE appointment SET status = 'COMPLETED', consultation_fee = consultation_fee + 350.00 WHERE id = @tx_appt_fail_id AND status = 'SCHEDULED'` (`mutation1_changed_rows = 1`).
2. **`SAVEPOINT after_appointment_update;`:** Marks an intermediate checkpoint inside the still-open transaction.
3. **Mutation 2 (after savepoint):** `INSERT INTO vaccination_record (pet_id, vaccine_name, vaccination_date) VALUES (@tx_pet_id, 'Savepoint Test Vaccine', '2026-12-22')`. Inside the transaction, both changes are visible (`COMPLETED`, `1000.00`, and `Savepoint Test Vaccine` row #20).
4. **`ROLLBACK TO SAVEPOINT after_appointment_update;`:** Undoes **only** Mutation 2 (`Savepoint Test Vaccine` disappears), while Mutation 1 (`COMPLETED`, `1000.00`) **remains visible** and the transaction stays open—it does **not** commit Mutation 1!
5. **`ROLLBACK;` (Full Rollback):** Ends the entire transaction and undoes Mutation 1 as well, restoring `appointment` to `SCHEDULED` and `650.00`.

*Note on DDL:* All tables use `ENGINE=InnoDB` and no `CREATE`/`ALTER` DDL statements are mixed into runtime transactions because MySQL DDL causes an implicit `COMMIT`.

---

## 4. Concurrency Risk, Spring Proxy Boundary & Safe CRUD Decisions

### 4.1 Concurrency Race & Chosen Control
- **Race Condition:** Suppose two receptionists simultaneously open `Appointment #5` (`Luna`, `SCHEDULED`, `₱650.00`) and submit `POST /api/appointments/5/complete-visit` at the same millisecond. Without locking or conditional updates, both transactions could read `status = 'SCHEDULED'` and execute `consultation_fee = consultation_fee + 350.00`, **double-charging** the client (`650 + 350 + 350 = 1350.00`) or failing inconsistently. Similarly, two receptionists booking `Dr. Roberto Cruz` at `2026-12-23 11:00:00` could bypass a plain `SELECT COUNT(*)` check and exceed daily capacity.
- **Chosen Control:**
  1. `completeVisitWithVaccination` acquires `SELECT ... FOR UPDATE` (`@Lock(LockModeType.PESSIMISTIC_WRITE)` on `AppointmentRepository.findByIdForUpdate`) **and** performs a conditional update (`WHERE id = :id AND status = 'SCHEDULED'`), asserting `changedRows == 1`. The second concurrent transaction blocks until the first commits, then observes `status = 'COMPLETED'` (`changedRows = 0`) and receives `409 Conflict`.
  2. `bookAppointment` locks the `Veterinarian` row (`findByIdForUpdate`) for the short duration of checking daily `SCHEDULED` count (`<= 5`) and slot uniqueness before `saveAndFlush`—never holding locks while a user fills out a form.
- **Spring `@Transactional` Trap Avoidance:** `@Transactional` methods (`completeVisitWithVaccination`, `bookAppointment`, `cancelAppointment`, `OwnerService.create/update/deleteById`, `PetService.create/update/deleteById`) are `public` methods invoked externally from `@RestController` beans through Spring's AOP proxy (never via internal `this.method()` self-invocation), and exceptions are propagated as `RuntimeException` subclasses (`ResourceNotFoundException`, `ResourceConflictException`, `DataIntegrityViolationException`)—never caught and swallowed inside the transactional method.

### 4.2 Safe CRUD, Parameter Binding & Delete Policy
- **Bound Parameters Only:** Every JPA derived query, `@Query` JPQL statement (`:id`, `:surcharge`, `:petId`), and Spring Data `save()` uses JDBC prepared statements with bound parameters (`?`), never string concatenation.
- **PK Lookup & Affected-Row Verification:** `update`, `patch`, and `deleteById` locate the target row by PK first (`404 ResourceNotFoundException` if absent) rather than returning false `200`/`204` successes when zero rows match; `markCompletedWithSurcharge` explicitly verifies `changedRows == 1`.
- **Deliberate Delete Policy (`ON DELETE RESTRICT` → `409 Conflict`):** Deleting an `Owner` who still owns `Pet` rows or deleting a `Pet` with `Appointment` history is rejected with `409 Conflict` rather than disabling FK checks or cascade-erasing financial/medical history. Unreferenced `Pet` deletion cascades only dependent `vaccination_record` rows (`ON DELETE CASCADE`).
