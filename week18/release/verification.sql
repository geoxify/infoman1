-- =============================================================================
-- Course: Information Management 1 (INFOMAN1)
-- Milestone: Week 16 — F4: Verified Database Integration
-- File: verification.sql
-- Target Database: vetclinic_test (dedicated disposable test DB; never run
--                  destructive or constraint-failure experiments on vetclinic_db)
-- =============================================================================
-- Prerequisites (in execution order):
--   1. `vetclinic_test` schema + CHECK constraints + views via `test_schema_sync.sql`.
--   2. Run with `mysql --force -u vetclinic_app -p < verification.sql` so deliberate
--      constraint-rejection statements log their expected SQLSTATE/ERROR codes and
--      continue to post-failure verification queries.
-- Isolation:
--   All synthetic rows use unique `W16-F4-%` / `09991616%` identifiers and are
--   cleaned up before seeding so execution order never alters assertions.
-- =============================================================================

USE vetclinic_test;

-- Clean prior Week 16 synthetic fixture rows (safe, scoped cleanup only)
DELETE a FROM appointment a
JOIN pet p ON p.id = a.pet_id
WHERE p.microchip_number LIKE 'MC-W16-SQL-%';

DELETE vr FROM vaccination_record vr
JOIN pet p ON p.id = vr.pet_id
WHERE p.microchip_number LIKE 'MC-W16-SQL-%';

DELETE FROM pet WHERE microchip_number LIKE 'MC-W16-SQL-%';
DELETE FROM owner WHERE phone_number LIKE '09991616%';
DELETE FROM veterinarian WHERE license_number LIKE 'PRC-W16-SQL-%';

-- -----------------------------------------------------------------------------
-- SECTION A: Deterministic Fictional Fixture Setup + Positive CRUD (DB-T01..T04)
-- -----------------------------------------------------------------------------
SELECT '=== SECTION A: CRUD & FIXTURE SETUP ===' AS step;

-- DB-T01: Valid CREATE (Owner, Veterinarians, Pet, Appointments, Vaccination)
INSERT INTO owner (first_name, last_name, phone_number) VALUES
    ('F4_Alice', 'DelaCruz', '09991616001'),
    ('F4_Bob',   'NoPets',   '09991616002');
SET @w16_owner_alice = (SELECT id FROM owner WHERE phone_number = '09991616001');
SET @w16_owner_bob   = (SELECT id FROM owner WHERE phone_number = '09991616002');

INSERT INTO veterinarian (first_name, last_name, specialization, license_number) VALUES
    ('Dr. F4_Busy', 'Santos', 'General Practice', 'PRC-W16-SQL-01'),
    ('Dr. F4_Zero', 'Idle',   'Avian & Exotic',   'PRC-W16-SQL-02');
SET @w16_vet_busy = (SELECT id FROM veterinarian WHERE license_number = 'PRC-W16-SQL-01');
SET @w16_vet_zero = (SELECT id FROM veterinarian WHERE license_number = 'PRC-W16-SQL-02');

INSERT INTO pet (microchip_number, name, species, breed, age, owner_id) VALUES
    ('MC-W16-SQL-01', 'W16_Mochi', 'Cat', 'Calico', 2, @w16_owner_alice),
    ('MC-W16-SQL-02', 'W16_Temp',  'Dog', 'Aspin',  1, @w16_owner_bob);
SET @w16_pet_mochi = (SELECT id FROM pet WHERE microchip_number = 'MC-W16-SQL-01');
SET @w16_pet_temp  = (SELECT id FROM pet WHERE microchip_number = 'MC-W16-SQL-02');

INSERT INTO vaccination_record (pet_id, vaccine_name, vaccination_date) VALUES
    (@w16_pet_mochi, 'FVRCP Core', '2026-10-01');

INSERT INTO appointment (pet_id, veterinarian_id, appointment_date, reason_for_visit, status, consultation_fee) VALUES
    (@w16_pet_mochi, @w16_vet_busy, '2026-12-20 09:00:00.000000', 'Initial wellness',  'COMPLETED', 500.00),
    (@w16_pet_mochi, @w16_vet_busy, '2026-12-21 10:00:00.000000', 'Cancelled consult', 'CANCELLED', 650.00),
    (@w16_pet_mochi, @w16_vet_busy, '2026-12-22 11:00:00.000000', 'Booster visit',     'SCHEDULED', 500.00);
SET @w16_appt_sched = (SELECT id FROM appointment WHERE pet_id = @w16_pet_mochi AND status = 'SCHEDULED');

-- DB-T02: List / Detail Read
SELECT '--- DB-T02: Detail Read ---' AS step;
SELECT p.id, p.microchip_number, p.name, p.species, p.age, CONCAT(o.first_name, ' ', o.last_name) AS owner_name
FROM pet p
JOIN owner o ON o.id = p.owner_id
WHERE p.id = @w16_pet_mochi;

-- DB-T03: Valid UPDATE
UPDATE pet SET age = 3, breed = 'Domestic Calico' WHERE id = @w16_pet_mochi;
SELECT '--- DB-T03: After Valid Update (Expected age=3, breed=Domestic Calico) ---' AS step;
SELECT id, name, breed, age FROM pet WHERE id = @w16_pet_mochi;

-- DB-T04: Valid DELETE (unreferenced pet @w16_pet_temp & unreferenced owner @w16_owner_bob)
DELETE FROM pet WHERE id = @w16_pet_temp;
DELETE FROM owner WHERE id = @w16_owner_bob;
SELECT '--- DB-T04: After Valid Delete (Expected 0 rows for MC-W16-SQL-02 & 09991616002) ---' AS step;
SELECT COUNT(*) AS remaining_temp_pets FROM pet WHERE microchip_number = 'MC-W16-SQL-02';
SELECT COUNT(*) AS remaining_temp_owners FROM owner WHERE phone_number = '09991616002';

-- -----------------------------------------------------------------------------
-- SECTION B: Constraint Rejection Tests (DB-T05, DB-T06, DB-T07) [DELIBERATE ERRORS]
-- -----------------------------------------------------------------------------
SELECT '=== SECTION B: DELIBERATE CONSTRAINT REJECTION TESTS ===' AS step;

-- DB-T05a: Rejected CHECK constraint (negative pet age -> ERROR 3819)
INSERT INTO pet (microchip_number, name, species, age, owner_id)
VALUES ('MC-W16-SQL-BADAGE', 'BadAge', 'Dog', -1, @w16_owner_alice);

-- DB-T05b: Rejected CHECK constraint (short whitespace-trimmed microchip '  A  ' -> ERROR 3819)
INSERT INTO pet (microchip_number, name, species, age, owner_id)
VALUES ('  A  ', 'ShortChip', 'Cat', 1, @w16_owner_alice);

-- DB-T05c: Rejected CHECK constraint (invalid appointment status 'PENDING' -> ERROR 3819)
INSERT INTO appointment (pet_id, veterinarian_id, appointment_date, reason_for_visit, status, consultation_fee)
VALUES (@w16_pet_mochi, @w16_vet_busy, '2026-12-23 09:00:00.000000', 'Invalid status test', 'PENDING', 500.00);

-- DB-T06: Duplicate unique microchip (uk_pet_microchip -> ERROR 1062)
INSERT INTO pet (microchip_number, name, species, age, owner_id)
VALUES ('MC-W16-SQL-01', 'DuplicateMochi', 'Cat', 2, @w16_owner_alice);

-- DB-T07: Invalid foreign key (non-existent owner_id = 999999 -> ERROR 1452)
INSERT INTO pet (microchip_number, name, species, age, owner_id)
VALUES ('MC-W16-SQL-BADFK', 'OrphanPet', 'Dog', 2, 999999);

-- DB-T13: Missing record / valid empty result set (0 rows, no SQL error)
SELECT '--- DB-T13: Missing Record / Empty Result Set (Expected 0 rows) ---' AS step;
SELECT id, name, species FROM pet WHERE id = 999999;
SELECT id, name, species FROM pet WHERE species = 'Dragon';

-- -----------------------------------------------------------------------------
-- SECTION C: Report Verification, Join Cardinality & Zero-Child Edge Case (DB-T08)
-- -----------------------------------------------------------------------------
SELECT '=== SECTION C: VIEW REPORT VERIFICATION (HAND-CALCULATED VS ACTUAL) ===' AS step;
-- Hand-calculated expectations for our W16 veterinarians:
--   Dr. F4_Busy Santos (PRC-W16-SQL-01):
--     3 appointments (1 COMPLETED 500.00, 1 CANCELLED 650.00, 1 SCHEDULED 500.00)
--     Expected: total_appointments = 3, scheduled_count = 1, total_fee_billed = 1000.00 (excludes CANCELLED!)
--   Dr. F4_Zero Idle (PRC-W16-SQL-02):
--     0 appointments
--     Expected: total_appointments = 0, scheduled_count = 0, total_fee_billed = 0.00 (preserved by LEFT JOIN!)
SELECT veterinarian_id, veterinarian_name, license_number, total_appointments, scheduled_count, total_fee_billed
FROM v_veterinarian_workload
WHERE license_number LIKE 'PRC-W16-SQL-%'
ORDER BY veterinarian_id;

-- Demonstrate COUNT(*) vs COUNT(a.id) and ON vs WHERE outer-join preservation pitfall:
SELECT
    v.id AS vet_id,
    v.license_number,
    COUNT(*) AS wrong_count_star_with_zero_rows,
    COUNT(a.id) AS correct_count_child_id,
    SUM(CASE WHEN a.status = 'SCHEDULED' THEN 1 ELSE 0 END) AS scheduled_in_on_or_case
FROM veterinarian v
LEFT JOIN appointment a
    ON a.veterinarian_id = v.id
   AND a.status <> 'CANCELLED'
WHERE v.license_number LIKE 'PRC-W16-SQL-%'
GROUP BY v.id, v.license_number
ORDER BY v.id;

-- -----------------------------------------------------------------------------
-- SECTION D: Multi-Record Transaction Commit & Post-Write Rollback (DB-T09..T10)
-- -----------------------------------------------------------------------------
SELECT '=== SECTION D: ATOMIC TRANSACTION COMMIT & POST-WRITE ROLLBACK ===' AS step;

-- DB-T10: Post-Write Failure & Full Rollback (BEFORE state: @w16_appt_sched is SCHEDULED, 500.00; 1 vaccine)
SELECT id, status, consultation_fee FROM appointment WHERE id = @w16_appt_sched;
SELECT COUNT(*) AS vax_before_rollback FROM vaccination_record WHERE pet_id = @w16_pet_mochi;

START TRANSACTION;
-- Write 1 succeeds inside transaction
UPDATE appointment
SET status = 'COMPLETED', consultation_fee = consultation_fee + 350.00
WHERE id = @w16_appt_sched AND status = 'SCHEDULED';
SELECT ROW_COUNT() AS write1_rows_updated;
SELECT id, status, consultation_fee AS fee_inside_uncommitted_tx FROM appointment WHERE id = @w16_appt_sched;

-- Write 2 fails on uk_pet_vaccine_date ('FVRCP Core', '2026-10-01') -> ERROR 1062
INSERT INTO vaccination_record (pet_id, vaccine_name, vaccination_date)
VALUES (@w16_pet_mochi, 'FVRCP Core', '2026-10-01');
ROLLBACK;

SELECT '--- DB-T10 AFTER ROLLBACK (Expected status=SCHEDULED, fee=500.00, vax=1) ---' AS step;
SELECT id, status, consultation_fee FROM appointment WHERE id = @w16_appt_sched;
SELECT COUNT(*) AS vax_after_rollback FROM vaccination_record WHERE pet_id = @w16_pet_mochi;

-- DB-T09: Successful Atomic Multi-Record Commit
START TRANSACTION;
UPDATE appointment
SET status = 'COMPLETED', consultation_fee = consultation_fee + 350.00
WHERE id = @w16_appt_sched AND status = 'SCHEDULED';
INSERT INTO vaccination_record (pet_id, vaccine_name, vaccination_date)
VALUES (@w16_pet_mochi, 'Anti-Rabies Booster', '2026-12-22');
COMMIT;

SELECT '--- DB-T09 AFTER COMMIT (Expected status=COMPLETED, fee=850.00, vax=2) ---' AS step;
SELECT id, status, consultation_fee FROM appointment WHERE id = @w16_appt_sched;
SELECT id, vaccine_name, vaccination_date FROM vaccination_record WHERE pet_id = @w16_pet_mochi ORDER BY id;

-- -----------------------------------------------------------------------------
-- SECTION E: EXPLAIN Query Plan Diagnostic
-- -----------------------------------------------------------------------------
SELECT '=== SECTION E: EXPLAIN QUERY PLAN & INDEX DIAGNOSTIC ===' AS step;
SHOW INDEX FROM appointment;

EXPLAIN
SELECT a.id, a.appointment_date, a.status, a.consultation_fee, p.name AS pet_name, v.last_name AS vet_name
FROM appointment a
JOIN pet p ON p.id = a.pet_id
JOIN veterinarian v ON v.id = a.veterinarian_id
WHERE a.veterinarian_id = @w16_vet_busy
  AND a.status = 'SCHEDULED'
ORDER BY a.appointment_date;

EXPLAIN FORMAT=TREE
SELECT a.id, a.appointment_date, a.status, a.consultation_fee, p.name AS pet_name, v.last_name AS vet_name
FROM appointment a
JOIN pet p ON p.id = a.pet_id
JOIN veterinarian v ON v.id = a.veterinarian_id
WHERE a.veterinarian_id = @w16_vet_busy
  AND a.status = 'SCHEDULED'
ORDER BY a.appointment_date;

-- Clean up synthetic Week 16 SQL fixture so vetclinic_test stays tidy
DELETE a FROM appointment a
JOIN pet p ON p.id = a.pet_id
WHERE p.microchip_number LIKE 'MC-W16-SQL-%';
DELETE vr FROM vaccination_record vr
JOIN pet p ON p.id = vr.pet_id
WHERE p.microchip_number LIKE 'MC-W16-SQL-%';
DELETE FROM pet WHERE microchip_number LIKE 'MC-W16-SQL-%';
DELETE FROM owner WHERE phone_number LIKE '09991616%';
DELETE FROM veterinarian WHERE license_number LIKE 'PRC-W16-SQL-%';
