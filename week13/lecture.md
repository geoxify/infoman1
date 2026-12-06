# INFOMAN1 Week 13 — F1: Connected Database Foundation and Views (Lecture)

**Course:** Information Management 1 (INFOMAN1)  
**Milestone:** F1 — Connected Database Foundation and Views (Week 13)  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**Domain:** Paws & Care Veterinary Clinic Management System (Dual-Course Shared System)  
**Linked WEBDEV2 Branch:** [`week13`](https://github.com/geoxify/webdev2/tree/week13)

---

## 1. Checkable System Requirements

The Veterinary Clinic Management System continues our approved INFOMAN1 (Weeks 3–5) and WEBDEV2 (Weeks 9–11) capstone project within a finishable scope:

| ID | Testable Requirement | Primary Tables | Verification Method |
|---|---|---|---|
| **REQ-1** | A clinic staff member can view a paginated, sorted, and species-filtered list of registered pets with unique microchip numbers and optional owner links. | `pet`, `owner` | `GET /api/pets`, `PetRestApiMilestone3Test`, `seed_verification.txt` |
| **REQ-2** | A clinic staff member can inspect an individual pet's complete profile, including linked owner contact details, vaccination history, and scheduled/completed appointments. | `pet`, `owner`, `vaccination_record`, `appointment`, `veterinarian` | `GET /api/pets/{id}`, `GET /api/owners/{id}`, `GET /api/pets/{id}/vaccinations`, `GET /api/appointments/pet/{id}` |
| **REQ-3** | A clinic staff member can browse all registered pet owners and view the pets belonging to a selected owner. | `owner`, `pet` | `GET /api/owners`, `GET /api/owners/{id}`, `Week13FrontendApiIntegrationTest` |
| **REQ-4** | A clinic staff member can view all clinic veterinarians and the full appointment schedule showing pet, owner, veterinarian, reason, consultation fee, and status. | `veterinarian`, `appointment`, `pet`, `owner` | `GET /api/veterinarians`, `GET /api/appointments`, `v_appointment_schedule` |
| **REQ-5** | The MySQL database must reject duplicate unique identifiers (pet `microchip_number`, veterinarian `license_number`, duplicate appointment slot, duplicate pet vaccine on the same date), invalid foreign keys, negative pet ages, negative consultation fees, invalid appointment statuses, and null required fields. | `owner`, `veterinarian`, `pet`, `appointment`, `vaccination_record` | `constraint_rejection_tests.txt` on disposable DB |
| **REQ-6** | Management reports must compute live appointment schedules, pet care totals, and veterinarian fee summaries directly from base tables via SQL views without duplicating stored data. | `v_appointment_schedule`, `v_pet_owner_directory`, `v_veterinarian_workload` | `view_before_after.txt` |

---

## 2. Honest Baseline Audit (Week 11 / Pre-F1 State)

| Component | Baseline Status | Exact Reference | Gap Identified & Week 13 Repair Plan |
|---|---|---|---|
| **Veterinary Clinic ERD & JPA Entities** (`Owner`, `Pet`, `Veterinarian`, `Appointment`, `VaccinationRecord`) | **Working (with gaps)** | `webdev2/src/main/java/com/example/webdev2/model/` (`Task5CapstoneModelTest.java`) | Entities existed from Week 9, but `Pet` lacked `length` / `NOT NULL` on `name` and `species`, `Appointment` lacked a `DECIMAL` fee column, and MySQL lacked `CHECK` constraints. **Repaired** in `infoman1/week13/schema.sql`, `Pet.java`, and `Appointment.java`. |
| **Dedicated Reproducible SQL Scripts** | **Missing (for capstone)** | `infoman1/week4/schema.sql` (older Week 4 names) vs `webdev2_week9` (Hibernate `ddl-auto=update`) | Week 11 relied on Hibernate `ddl-auto=update` in `webdev2_week9`, which mixed unrelated lab tables (`app_users`, `students`, `employees`) and generated unnamed constraints without `CHECK` rules. **Repaired** by creating `infoman1/week13/schema.sql`, `seed.sql`, and `views.sql` targeting dedicated `vetclinic_db` and setting `spring.jpa.hibernate.ddl-auto=none`. |
| **Seeded Relational Data** | **Incomplete** | `webdev2/src/main/java/com/example/webdev2/runner/PetDataSeeder.java` | `webdev2_week9.pet` had 6 rows with `age = NULL` and `owner_id = NULL`, while `owner`, `veterinarian`, `appointment`, and `vaccination_record` had 0 persistent rows. **Repaired** via deterministic `infoman1/week13/seed.sql` linking all 5 tables. |
| **SQL Views / Reports** | **Missing** | None in `webdev2` or `infoman1` for F1 | No reusable SQL views existed over the capstone schema. **Repaired** by creating `v_appointment_schedule`, `v_pet_owner_directory`, and `v_veterinarian_workload` in `infoman1/week13/views.sql`. |
| **Pet REST API (`/api/pets`)** | **Working** | `PetController.java`, `PetService.java`, `PetRestApiMilestone3Test.java`, `Lab11Milestone3Test.java` | Full DTO-backed CRUD, pagination, species filtering, and `GlobalExceptionHandler` worked (46/46 tests passing). Preserved completely. |
| **Related Resource Read APIs (`/api/owners`, `/api/veterinarians`, `/api/appointments`, `/api/pets/{id}/vaccinations`)** | **Missing** | Only `PetController` and `EnrollmentController` existed | Browser could not inspect owner details, veterinarians, appointments, or vaccination history. **Repaired** by adding DTO-backed read controllers/services in `webdev2` (`week13`). |
| **Browser UI & Startup Compatibility** | **Incomplete / Conflict** | `TaskController.java` (`@GetMapping("/")`), `UserLifecycleRunner.java` | No vanilla JS frontend existed, `TaskController` redirected `/` to `/tasks`, and `UserLifecycleRunner` queried `app_users` on startup. **Repaired** by building `src/main/resources/static/` vanilla JS portal, removing `/` redirect from `TaskController`, and gating `UserLifecycleRunner` with `@ConditionalOnProperty`. |

---

## 3. Relational Design Reasoning & ERD

### 3.1 Entity-Relationship Diagram

```mermaid
erDiagram
    OWNER ||--o{ PET : "owns (1:N, owner_id nullable)"
    PET ||--o{ VACCINATION_RECORD : "receives (1:N, CASCADE delete)"
    PET ||--o{ APPOINTMENT : "books (1:N, RESTRICT delete)"
    VETERINARIAN ||--o{ APPOINTMENT : "attends (1:N, RESTRICT delete)"

    OWNER {
        BIGINT id PK "AUTO_INCREMENT"
        VARCHAR(50) first_name "NOT NULL"
        VARCHAR(50) last_name "NOT NULL"
        VARCHAR(20) phone_number "NOT NULL, CHECK len>=7"
    }

    VETERINARIAN {
        BIGINT id PK "AUTO_INCREMENT"
        VARCHAR(50) first_name "NOT NULL"
        VARCHAR(50) last_name "NOT NULL"
        VARCHAR(100) specialization "NOT NULL"
        VARCHAR(40) license_number "NOT NULL, UNIQUE"
    }

    PET {
        BIGINT id PK "AUTO_INCREMENT"
        VARCHAR(50) microchip_number "NOT NULL, UNIQUE"
        VARCHAR(100) name "NOT NULL"
        VARCHAR(50) species "NOT NULL"
        VARCHAR(100) breed "NULL"
        INT age "NULL, CHECK age>=0"
        BIGINT owner_id FK "NULL -> owner(id)"
    }

    APPOINTMENT {
        BIGINT id PK "AUTO_INCREMENT"
        BIGINT pet_id FK "NOT NULL -> pet(id)"
        BIGINT veterinarian_id FK "NOT NULL -> veterinarian(id)"
        DATETIME(6) appointment_date "NOT NULL"
        VARCHAR(255) reason_for_visit "NOT NULL"
        VARCHAR(30) status "NOT NULL, CHECK IN ('SCHEDULED','COMPLETED','CANCELLED')"
        DECIMAL(10_2) consultation_fee "NOT NULL, CHECK >= 0.00"
    }

    VACCINATION_RECORD {
        BIGINT id PK "AUTO_INCREMENT"
        BIGINT pet_id FK "NOT NULL -> pet(id)"
        VARCHAR(100) vaccine_name "NOT NULL"
        DATE vaccination_date "NOT NULL"
    }
```

### 3.2 Key Separation, Functional Dependencies, and Anomalies Prevented

- **Why facts are separated by determinant key:**  
  Owner details (`first_name`, `last_name`, `phone_number`) depend solely on `owner.id`, veterinarian credentials (`specialization`, `license_number`) depend solely on `veterinarian.id`, and pet attributes (`microchip_number`, `name`, `species`, `breed`, `age`) depend solely on `pet.id`. Repeating `owner_id` across multiple rows of `pet` (e.g., Carlos Mendoza owning both Bantay and Max) or repeating `pet_id` and `veterinarian_id` in `appointment` is **expected foreign-key referencing**, not a normalization violation, because only the atomic surrogate FK is stored rather than copying non-key owner or veterinarian attributes.
- **Functional Dependencies (3NF):**
  1. `owner.id -> first_name, last_name, phone_number`
  2. `pet.id -> microchip_number, name, species, breed, age, owner_id` (and candidate key `microchip_number -> id, name, species, breed, age, owner_id`)
  3. `appointment.id -> pet_id, veterinarian_id, appointment_date, reason_for_visit, status, consultation_fee` with composite candidate key `(pet_id, veterinarian_id, appointment_date)` enforced by `uk_pet_vet_datetime`.
- **Anomalies Prevented:**
  - **Update Anomaly:** If Carlos Mendoza changes his phone number (`09171234567`), only one row in `owner` (`id = 1`) is updated; neither Bantay (`pet.id = 1`) nor Max (`pet.id = 5`) nor their appointments store duplicated phone numbers that could go out of sync.
  - **Insert Anomaly:** A newly hired veterinarian (`veterinarian`) or newly registered owner (`owner`) can be inserted cleanly before any appointment is scheduled for them.
  - **Delete Anomaly:** Cancelling or deleting an appointment does not erase the pet, its owner, or the veterinarian from the clinic directory, while `ON DELETE RESTRICT` on `fk_pet_owner` and `fk_appointment_pet` prevents accidentally deleting a parent record that still has active child history.

---

## 4. SQL View Reasoning (Live Query vs. Copied Table)

Three SQL views are defined in [`views.sql`](./views.sql):
1. **`v_appointment_schedule`** — Joins `appointment` → `pet` → `owner` (via `LEFT JOIN` because `pet.owner_id` is nullable) and `veterinarian`.
2. **`v_pet_owner_directory`** — Combines `pet`, `owner`, and pre-aggregated appointment/vaccination subqueries so multi-child totals (`total_appointments`, `total_consultation_fees`, `total_vaccinations`) avoid Cartesian row multiplication.
3. **`v_veterinarian_workload`** — Direct `GROUP BY` report summarizing each veterinarian's appointment count, scheduled count, and billed fees.

### 4.1 Live Query Behavior & Observed Output
A normal MySQL `VIEW` stores a `SELECT` query definition in the data dictionary—not a copied or materialized snapshot. In [`evidence/view_before_after.txt`](./evidence/view_before_after.txt), updating `appointment.id = 5` (`Luna`) in the base table changed the view results immediately **without recreating any view**:
- **Before:** `v_appointment_schedule` returned `status = SCHEDULED`, `consultation_fee = 650.00`; `v_veterinarian_workload` (`id = 2`, Dr. Elena Torres) returned `total_fee_billed = 2000.00`.
- **After `UPDATE appointment SET consultation_fee = 900.00, status = 'COMPLETED' WHERE id = 5`:** `v_appointment_schedule` immediately returned `status = COMPLETED`, `consultation_fee = 900.00`, and `v_veterinarian_workload` reflected `total_fee_billed = 2250.00` (restored to `650.00` / `SCHEDULED` afterward).

### 4.2 `GROUP BY`, `WHERE` vs. `HAVING`, and Update/Security Limitations
- **`WHERE` vs. `HAVING`:** In `evidence/view_before_after.txt`, `WHERE a.status = 'COMPLETED'` filters individual appointment rows **before** grouping by veterinarian (`v.id, v.first_name, v.last_name`), whereas `HAVING SUM(a.consultation_fee) >= 900.00` filters aggregated veterinarian groups **after** `SUM(a.consultation_fee)` is computed (returning Dr. Roberto Cruz at `950.00` and Dr. Elena Torres at `1750.00`, while excluding Dr. Samuel Navarro at `700.00`).
- **Update Limitations:** Multi-table join views (`v_appointment_schedule`) and aggregate `GROUP BY` views (`v_veterinarian_workload`) are used strictly for **read reporting**; `INSERT`, `UPDATE`, and `DELETE` operations are executed against the underlying normalized base tables (`pet`, `owner`, `appointment`, etc.).
- **Security Note:** A view is not automatically a security boundary; MySQL evaluates `SQL SECURITY DEFINER` vs `INVOKER` and caller privileges—which will be locked down explicitly in Week 15 (F3).

---

## 5. Integration, Configuration, and Diagnosed Issue

### 5.1 End-to-End Application Read Trace (`GET /api/pets?page=0&size=5&sort=id,asc` & `GET /api/pets/1`)
1. **Browser (`webdev2/src/main/resources/static/app.js`):** `loadPets()` invokes `apiGet("/api/pets?page=0&size=5&sort=id,asc")` via `fetch()`, then `loadPetDetail(1)` fetches `/api/pets/1`, `/api/owners/1`, `/api/pets/1/vaccinations`, and `/api/appointments/pet/1`.
2. **Controller (`PetController.java`):** `@GetMapping` binds query parameters (`page`, `size`, `sort`, `direction`, `species`) and delegates to `PetService.findAll(...)`.
3. **Service (`PetService.java`):** Inside `@Transactional(readOnly = true)`, validates the sort field against `ALLOWED_SORT_FIELDS`, caps `size` at `MAX_PAGE_SIZE = 100`, queries `PetRepository.findAll(pageable)`, and maps each `Pet` entity to `PetDTO` via `toDTO(pet)` before returning so lazy `owner`, `appointments`, and `vaccinationRecords` proxies never escape the transaction.
4. **Repository & JDBC (`PetRepository` → Hibernate ORM → HikariCP → `mysql-connector-j`):** Spring Data JPA executes parameterized SQL (`select p1_0.id, ... from pet p1_0 order by p1_0.id asc limit ?`) over JDBC to `jdbc:mysql://localhost:3306/vetclinic_db` as `vetclinic_app`.
5. **Database → UI:** MySQL returns the 5 seeded pet rows (`Bantay` through `Max`) with `totalElements = 6`, serialized as JSON `Page<PetDTO>`, and rendered safely in the DOM using `document.createElement` and `.textContent`.

### 5.2 Secret Handling
Database host, URL, username, and password are stored via environment variables (`DB_URL`, `DB_USERNAME`, `DB_PASSWORD`) or the gitignored `src/main/resources/application-local.properties` file. Only placeholder defaults (`your_mysql_password`) appear in committed `application.properties`. Frontend JavaScript (`config.js`) holds only the public HTTP API base (`""` on same-origin `:8080`, or `"http://localhost:8080"` for cross-origin static dev) and never receives any database credentials.

### 5.3 Diagnosed Startup Connection / Schema Issue
Following the diagnostic order (**server running → host/port reachable → database exists → credentials accepted → tables exist → query/mapping correct**):
- **Symptom:** MySQL was running (`26.7.0`), port `3306` was reachable, `vetclinic_db` existed, and `vetclinic_app` authenticated cleanly, yet `./mvnw spring-boot:run` terminated with:
  `java.sql.SQLSyntaxErrorException: Table 'vetclinic_db.app_users' doesn't exist`
- **Root Cause:** Although `spring.jpa.hibernate.ddl-auto=none` prevented Hibernate from creating unrelated Week 8 lab tables in `vetclinic_db`, an old Week 8 `CommandLineRunner` (`UserLifecycleRunner.java`) still executed `SELECT COUNT(u) FROM User u` against `app_users` at startup.
- **Fix:** Gated `UserLifecycleRunner` with `@ConditionalOnProperty(name = "app.lab-demos.enabled", havingValue = "true", matchIfMissing = false)` so the Veterinary Clinic application runs cleanly against `vetclinic_db` without requiring legacy Week 8 lab tables.
