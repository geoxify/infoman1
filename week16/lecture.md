# INFOMAN1 Week 16 — F4: Verified Database Integration (Lecture)

**Course:** Information Management 1 (`INFOMAN1`)  
**Milestone:** F4 — Verified Database Integration (Week 16)  
**Student:** Geoff Benedict P. Cariño (`2511028`)  
**INFOMAN1 Folder:** [`week16/`](https://github.com/geoxify/infoman1/tree/main/week16)  
**Linked WEBDEV2 Branch:** [`https://github.com/geoxify/webdev2/tree/week16`](https://github.com/geoxify/webdev2/tree/week16)

---

## 1. Three Meaningful Test Choices & Boundary Reasoning

1. **Boundary Validation vs. Database `CHECK` Enforcement (`DB-T05b`):**
   - *Why chosen:* A naive test inserts `NULL` or `""`, which any basic `@NotBlank` annotation rejects. Testing a whitespace-padded short value (`'  A  '`, raw length 5, trimmed length 1) exposes a subtle mismatch between Java string length checks and MySQL's `CONSTRAINT chk_pet_microchip CHECK (CHAR_LENGTH(TRIM(microchip_number)) >= 3)`.
   - *What it proves:* MySQL enforces domain integrity independently via `ERROR 3819` even when an external SQL client or misconfigured DTO attempts to persist `'  A  '`, while the fixed Spring Boot DTO `@Pattern` + `PetService` trimmed check prevents that invalid value from reaching the DB as an unhandled constraint failure.

2. **Multi-Record Post-Write Rollback After `Write 1` (`DB-T10`):**
   - *Why chosen:* Testing a failure *before* any write (e.g., non-existent appointment ID `999999`) proves input validation, not transaction atomicity. Only forcing a constraint failure *after* `Write 1` (`UPDATE appointment SET status = 'COMPLETED', consultation_fee = consultation_fee + 350.00`) has already modified a row inside the active InnoDB transaction proves that `ROLLBACK` undoes partial state across both tables.
   - *What it proves:* In [`verification.sql`](./verification.sql) Section D (`DB-T10`), `SELECT ROW_COUNT()` confirmed `Write 1` modified `1` row (`COMPLETED`, `850.00` inside the uncommitted transaction), then `Write 2` hit `ERROR 1062` on `uk_pet_vaccine_date`, and after `ROLLBACK`, `appointment #50` returned to `SCHEDULED` at `500.00` with `vaccination_record` count still `1`.

3. **Zero-Child Outer-Join & Cancelled-Fee Aggregation (`DB-T08`):**
   - *Why chosen:* Testing views only on populated baseline records can hide inner-join regressions or `COUNT(*)` off-by-one bugs. Including a synthetic veterinarian with zero appointments (`Dr. F4_Zero Idle`) alongside a veterinarian with `COMPLETED`, `CANCELLED`, and `SCHEDULED` appointments (`Dr. F4_Busy Santos`) verifies join preservation, `COUNT(a.id)` accuracy, and business-rule fee filtering simultaneously.

---

## 2. Independent Report Verification (`v_veterinarian_workload`)

In [`verification.sql`](./verification.sql) Section C (output in [`evidence/verification_output.txt`](./evidence/verification_output.txt)), we seeded two isolated fictional veterinarians in `vetclinic_test` and computed expected values by hand before querying `v_veterinarian_workload`:

| Veterinarian | Seeded Appointments | Hand-Calculated Expected Output | Actual `v_veterinarian_workload` Output |
|---|---|---|---|
| **Dr. F4_Busy Santos** (`PRC-W16-SQL-01`) | 1 `COMPLETED` (`500.00`), 1 `CANCELLED` (`650.00`), 1 `SCHEDULED` (`500.00`) | `total_appointments = 3`, `scheduled_count = 1`, `total_fee_billed = 1000.00` (`500 + 500`, excluding `CANCELLED`) | `total_appointments = 3`, `scheduled_count = 1`, `total_fee_billed = 1000.00` |
| **Dr. F4_Zero Idle** (`PRC-W16-SQL-02`) | 0 appointments | `total_appointments = 0`, `scheduled_count = 0`, `total_fee_billed = 0.00` | `total_appointments = 0`, `scheduled_count = 0`, `total_fee_billed = 0.00` |

We also verified the `vetclinic_db` baseline view rows (`Dr. Roberto Cruz`: `2 / 0 / 950.00`; `Dr. Elena Torres`: `3 / 2 / 2000.00`; `Dr. Samuel Navarro`: `1 / 0 / 700.00`).

### Join Cardinality & Filter Placement Analysis
- **`COUNT(*)` vs. `COUNT(a.id)`:** In `LEFT JOIN appointment a ON a.veterinarian_id = v.id`, an unmatched parent (`Dr. F4_Zero Idle`) produces one NULL-padded row. `COUNT(*)` counts that NULL-padded row as `1` (actually observed as `wrong_count_star_with_zero_rows = 1` in `verification_output.txt`), whereas `COUNT(a.id)` ignores `NULL` and returns `0`.
- **`ON` vs. `WHERE` Filtering:** Placing a child predicate like `a.status <> 'CANCELLED'` in `WHERE` turns the `LEFT JOIN` into an effective `INNER JOIN` because `a.status` is `NULL` for unmatched veterinarians (`NULL <> 'CANCELLED'` evaluates to `UNKNOWN`), dropping `Dr. F4_Zero Idle`. Keeping `a.status <> 'CANCELLED'` inside the `ON` clause (or inside `SUM(CASE WHEN a.status <> 'CANCELLED' ... END)` as `v_veterinarian_workload` does) preserves zero-appointment veterinarians cleanly.

---

## 3. Cross-Layer Root-Cause Diagnosis

- **Symptom:** Submitting `POST /api/pets` with `"microchipNumber": "  A  "` (or omitting required fields on `PUT /api/pets/{id}`) bypassed Java Bean Validation in `CreatePetRequest` / `UpdatePetRequest`, reached `PetService` (which trimmed `"  A  "` to `"A"`), and failed inside MySQL `vetclinic_db` with `chk_pet_microchip` (`ERROR 3819`), surfacing to the API client as `409 Conflict` (`"Database integrity constraint prevented saving this record."`) instead of `400 Bad Request` with a field error. Meanwhile, on `vetclinic_test`, the missing `CHECK` constraints allowed `"A"` to persist silently!
- **Cross-Layer Trace:**
  1. **UI / Request DTO (`CreatePetRequest`, `UpdatePetRequest`):** `@Size(min = 3, max = 50)` measured raw string length (`"  A  "` = 5), and `PUT /api/pets/{id}` shared the nullable `UpdatePetRequest` with `PATCH`.
  2. **Service (`PetService`):** `requireNonBlank` trimmed `"  A  "` to `"A"` without checking trimmed minimum length `>= 3`.
  3. **MySQL (`vetclinic_db` vs. `vetclinic_test`):** `vetclinic_db.pet` enforced `chk_pet_microchip CHECK (CHAR_LENGTH(TRIM(microchip_number)) >= 3)`, whereas Hibernate `ddl-auto=update` on `vetclinic_test` never created `CHECK` constraints.
- **Fix at Responsible Layers & Retest:**
  - Added dedicated `PutPetRequest` for `PUT /api/pets/{id}`, added trimmed-length `@Pattern` constraints across `CreatePetRequest`, `PutPetRequest`, `UpdatePetRequest`, `OwnerUpsertRequest`, `PatchOwnerRequest`, and `BookAppointmentRequest`, added `requireMinTrimmedLength` in `PetService`, and synced `CHECK` constraints + views onto `vetclinic_test` via [`test_schema_sync.sql`](./test_schema_sync.sql).
  - Retested via `Week16ApiSecurityTest.validationRejectsWhitespacePaddedMicrochipAndIncompletePut` (`400 Bad Request` with `errors[*].field` = `microchipNumber` / `species`) and `verification.sql` (`ERROR 3819` on `chk_pet_microchip`).

---

## 4. `EXPLAIN` Query Plan Interpretation & Index Tradeoff

We inspected the schedule filter query on `vetclinic_db` (`SHOW INDEX FROM appointment` and `EXPLAIN FORMAT=TRADITIONAL` / `EXPLAIN FORMAT=TREE`, captured in [`evidence/privilege_denial_and_explain.txt`](./evidence/privilege_denial_and_explain.txt) and [`evidence/verification_output.txt`](./evidence/verification_output.txt)):

```sql
SELECT a.id, a.appointment_date, a.status, a.consultation_fee, p.name AS pet_name, v.last_name AS vet_name
FROM appointment a
JOIN pet p ON p.id = a.pet_id
JOIN veterinarian v ON v.id = a.veterinarian_id
WHERE a.veterinarian_id = 2 AND a.status = 'SCHEDULED'
ORDER BY a.appointment_date;
```

### Observed `EXPLAIN FORMAT=TRADITIONAL` Plan (`vetclinic_db`)
| table | type | possible_keys | key | key_len | ref | rows | filtered | Extra |
|---|---|---|---|---|---|---|---|---|
| `v` (`veterinarian`) | `const` | `PRIMARY` | `PRIMARY` | `8` | `const` | `1` | `100.00` | `Using filesort` |
| `a` (`appointment`) | `ref` | `uk_pet_vet_datetime,fk_appointment_veterinarian` | `fk_appointment_veterinarian` | `8` | `const` | `3` | `16.67` | `Using where` |
| `p` (`pet`) | `eq_ref` | `PRIMARY` | `PRIMARY` | `8` | `vetclinic_db.a.pet_id` | `1` | `100.00` | `NULL` |

### Plan Interpretation & Index Tradeoff
- **How MySQL executes it:**
  1. `veterinarian` (`v`) resolves immediately as a single `const` row via its `PRIMARY` key (`veterinarian_id = 2`).
  2. `appointment` (`a`) uses a non-unique index lookup (`type = ref`) on `fk_appointment_veterinarian` (`veterinarian_id = 2`), scanning an estimated `3` rows, then applies `Using where` (`a.status = 'SCHEDULED'`) and `Using filesort` to sort by `a.appointment_date`.
  3. `pet` (`p`) joins via single-row primary key lookup (`type = eq_ref` on `vetclinic_db.a.pet_id`).
- **Index Candidate:** A composite index `idx_appointment_vet_status_date (veterinarian_id, status, appointment_date)` matches the equality predicates (`veterinarian_id`, `status`) on the leading columns and orders the trailing `appointment_date` column, which would satisfy both `AppointmentRepository.countScheduledForVetInWindow` and this ordered schedule query via an index range scan without a filesort.
- **Why Not Added Now (Tradeoff):** On our 6-row baseline (`vetclinic_db` / `vetclinic_test`), the entire `appointment` table fits inside a single 16 KB InnoDB page, so adding a fourth index (`PRIMARY`, `uk_pet_vet_datetime`, `fk_appointment_veterinarian` already exist) yields no meaningful read gain while increasing write amplification on `INSERT` and every status `UPDATE` (`SCHEDULED` → `COMPLETED` / `CANCELLED`). Documenting `idx_appointment_vet_status_date` as a scale-triggered additive migration preserves write efficiency today.
