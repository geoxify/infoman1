# INFOMAN1 Week 16 — F4: Defects Diagnosed, Fixed & Retested

**Milestone:** F4 — Verified Database Integration & Tested Feature-Complete Application  
**Repositories:** `infoman1/week16/` & `webdev2` (`week16` branch)

---

## Defect 1 — Whitespace-Padded Input Bypass & Incomplete `PUT /api/pets/{id}` Validation

- **Symptom:** Submitting `POST /api/pets` with `"microchipNumber": "  A  "` (5 chars including spaces) or `PUT /api/pets/{id}` with missing `species` bypassed Bean Validation. In `vetclinic_db`, `"  A  "` was trimmed to `"A"` by `PetService` and rejected by MySQL `chk_pet_microchip` (`ERROR 3819`), surfacing as `409 Conflict` (`"Database integrity constraint prevented saving this record."`) instead of `400 Bad Request` with a field error. On `vetclinic_test` (prior to constraint sync), `"A"` persisted silently.
- **Reproduction Steps:**
  1. Send `POST /api/pets` as `ROLE_MANAGER` with `{"microchipNumber": "  A  ", "name": "Mochi", "species": "Cat"}`.
  2. Send `PUT /api/pets/1` with `{"microchipNumber": "MC-2026-001", "name": "Bantay"}` (missing `species`).
- **Expected vs. Actual:**
  - *Expected:* Both return `400 Bad Request` with structured `errors` entries identifying `microchipNumber` / `species`.
  - *Actual (Before Fix):* `POST` with `"  A  "` failed at MySQL `chk_pet_microchip` (`409` on `vetclinic_db`) or saved `"A"` (on unsynced `vetclinic_test`); `PUT` returned `400` without `fieldErrors`.
- **Root Cause:** `CreatePetRequest` and `UpdatePetRequest` validated raw untrimmed string length (`@Size(min = 3)`), `OwnerUpsertRequest`/`PatchOwnerRequest` allowed `\s` inside `phoneNumber` min-length validation, `PUT /api/pets/{id}` shared the nullable `UpdatePetRequest` with `PATCH`, and `GlobalExceptionHandler` lacked an explicit `chk_` branch.
- **Changed Files & Fix:**
  - Created [`PutPetRequest.java`](https://github.com/geoxify/webdev2/blob/week16/src/main/java/com/example/webdev2/dto/PutPetRequest.java) (`@NotBlank` + trimmed-length `@Pattern` on `microchipNumber`).
  - Updated `CreatePetRequest.java`, `UpdatePetRequest.java`, `OwnerUpsertRequest.java`, `PatchOwnerRequest.java`, `BookAppointmentRequest.java`, `PetController.java`, `PetService.java` (`requireMinTrimmedLength`), and `GlobalExceptionHandler.java`.
- **Retest Result:** **PASS** — Verified in `Week16ApiSecurityTest.validationRejectsWhitespacePaddedMicrochipAndIncompletePut` (`400` with `errors[*].field` = `microchipNumber` / `species`) and in [`verification_output.txt`](./evidence/verification_output.txt) (`DB-T05b` rejects `'  A  '` at MySQL `chk_pet_microchip` with `ERROR 3819`).

---

## Defect 2 — `vetclinic_test` Schema Drift, Pet Vaccination Delete Parity & Test Seeder Leakage

- **Symptom:** Running `DELETE /api/pets/{id}` on a pet that had `vaccination_record` rows (and zero appointments) succeeded on `vetclinic_db` (via `fk_vaccination_pet ... ON DELETE CASCADE`), yet failed with `409 Conflict` FK violation on `vetclinic_test`. Additionally, `vetclinic_test` lacked all 12 `CHECK` constraints and 3 SQL views, and `src/test/resources/application.properties` inherited `app.seed.users.enabled=true` from local dev config.
- **Reproduction Steps:**
  1. Inspect `information_schema.TABLE_CONSTRAINTS` on `vetclinic_test` vs. `vetclinic_db`.
  2. Create a pet with 1 `VaccinationRecord` (0 appointments) and call `DELETE /api/pets/{id}` against `vetclinic_test`.
- **Expected vs. Actual:**
  - *Expected:* `vetclinic_test` enforces the same `CHECK` constraints and views as `vetclinic_db`; deleting a pet without appointments cascades to its `vaccination_record` rows (`204 No Content`); test runs do not seed dev users.
  - *Actual (Before Fix):* `vetclinic_test` had 0 `CHECK` constraints and 0 views; Hibernate generated `FKq6eysqrbvg8ob1ead0fu83orl` without `ON DELETE CASCADE` while `Pet.vaccinationRecords` lacked `CascadeType.REMOVE`, causing delete failure in tests.
- **Root Cause:** `src/test/resources/application.properties` relied on Hibernate `ddl-auto=update` without applying `schema.sql` `CHECK` constraints/views, `Pet.java` omitted `CascadeType.REMOVE` on `vaccinationRecords`, and `src/test/resources/application.properties` did not override `app.seed.users.enabled=false`.
- **Changed Files & Fix:**
  - Added [`./test_schema_sync.sql`](./test_schema_sync.sql) (idempotently adds all 12 `CHECK` constraints and 3 SQL views to `vetclinic_test`).
  - Added `CascadeType.REMOVE` to `Pet.vaccinationRecords` in `Pet.java` (matching `ON DELETE CASCADE` after `PetService.deleteById` verifies zero appointments).
  - Set `app.seed.users.enabled=false` in `webdev2/src/test/resources/application.properties`.
- **Retest Result:** **PASS** — Verified in [`evidence/test_schema_sync.txt`](./evidence/test_schema_sync.txt), `Week16ApiSecurityTest.authorizedManagerCrudAndCascadeDeleteSucceeds` (`204 No Content`), and full `.\mvnw.cmd test` (`65/65` passing).

---

## Defect 3 — Frontend Stale Button Label After `PUT` Edit & Unsynced Pet Detail on Cancel

- **Symptom:** During live browser UAT (`UAT-6`), submitting an edit on the Pet form (`PUT /api/pets/{id}`) reset the form header to `"Create Mode (POST)"` but left the submit button text as `"Save Changes (PUT)"`. Separately, cancelling an appointment via `PATCH /api/appointments/{id}/cancel` did not refresh the open Pet Detail panel if that pet was currently selected, and login issued duplicate `GET /api/owners` requests.
- **Reproduction Steps:**
  1. Click `Edit` on a pet, save changes (`PUT`), and inspect the submit button text immediately after completion.
  2. Inspect a pet with a `SCHEDULED` appointment, cancel that appointment in `Appointments & Workflows`, and inspect the Pet Detail panel.
- **Expected vs. Actual:**
  - *Expected:* Submit button resets to `"Register Pet"`, Pet Detail reflects `CANCELLED`, and non-managers do not trigger redundant owner selector calls.
  - *Actual (Before Fix):* `handlePetFormSubmit`'s `finally` block executed `submitBtn.textContent = originalLabel` when `isEdit` was `true` and `state.editingPetId` was already reset to `null`; `handleCancelAppointment` omitted `loadPetDetail(updated.petId)`.
- **Changed Files & Fix:**
  - Updated `app.js`: replaced the `finally` branch with `submitBtn.textContent = state.editingPetId != null ? "Save Changes (PUT)" : "Register Pet"`, added `loadPetDetail(updated.petId)` refresh inside `handleCancelAppointment`, and removed the duplicate `loadOwnerSelectorOptions()` call in `enterAuthenticatedApp()`.
- **Retest Result:** **PASS** — Verified `UAT-1` through `UAT-9` in live browser against `http://localhost:8080/` and re-ran `.\mvnw.cmd test` (`65/65` passing) after the final `app.js` edit.
