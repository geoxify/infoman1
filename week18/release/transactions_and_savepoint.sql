-- =============================================================================
-- Course: Information Management 1 (INFOMAN1)
-- Milestone: Week 14 — F2: CRUD and Reliable Transactions
-- File: transactions.sql
-- Target Database: vetclinic_test (disposable seeded database; never run failure
--                  experiments on production user data)
-- Author: Geoff Benedict P. Cariño
-- =============================================================================
-- Prerequisites:
--   1. Schema and seed from infoman1/week13/schema.sql & seed.sql (or Spring Boot
--      test initialization) exist on the disposable database vetclinic_test.
--   2. InnoDB storage engine is used for all tables (supports row locks,
--      transactions, COMMIT, ROLLBACK, and SAVEPOINT).
-- Execution:
--   Run Scenarios 1–3 sequentially or via mysql --force < transactions.sql to
--   capture expected before/after rows and the controlled ERROR 1062 post-write
--   constraint failure.
-- =============================================================================

USE vetclinic_test;

-- Ensure clean disposable fixture (only touches synthetic MC-TX-W14-% rows)
DELETE vr FROM vaccination_record vr
JOIN pet p ON p.id = vr.pet_id
WHERE p.microchip_number = 'MC-TX-W14-901';

DELETE a FROM appointment a
JOIN pet p ON p.id = a.pet_id
WHERE p.microchip_number = 'MC-TX-W14-901';

DELETE FROM pet WHERE microchip_number = 'MC-TX-W14-901';
DELETE FROM owner WHERE phone_number = '09990001414';
DELETE FROM veterinarian WHERE license_number = 'PRC-VET-TX-W14';

-- Seed deterministic disposable records for Week 14 transaction experiments
INSERT INTO owner (first_name, last_name, phone_number)
VALUES ('TX_Demo', 'Owner', '09990001414');
SET @tx_owner_id = LAST_INSERT_ID();

INSERT INTO veterinarian (first_name, last_name, specialization, license_number)
VALUES ('Dr. TX', 'Demo', 'General Practice & Surgery', 'PRC-VET-TX-W14');
SET @tx_vet_id = LAST_INSERT_ID();

INSERT INTO pet (microchip_number, name, species, breed, age, owner_id)
VALUES ('MC-TX-W14-901', 'TX_Toby', 'Dog', 'Corgi', 2, @tx_owner_id);
SET @tx_pet_id = LAST_INSERT_ID();

INSERT INTO vaccination_record (pet_id, vaccine_name, vaccination_date)
VALUES (@tx_pet_id, 'Anti-Rabies', '2026-10-01');

INSERT INTO appointment (pet_id, veterinarian_id, appointment_date, reason_for_visit, status, consultation_fee)
VALUES
    (@tx_pet_id, @tx_vet_id, '2026-12-20 10:00:00.000000', 'Annual checkup & booster', 'SCHEDULED', 650.00),
    (@tx_pet_id, @tx_vet_id, '2026-12-22 14:00:00.000000', 'Follow-up vaccination', 'SCHEDULED', 650.00);

SET @tx_appt_success_id = (SELECT id FROM appointment WHERE pet_id = @tx_pet_id AND appointment_date = '2026-12-20 10:00:00.000000');
SET @tx_appt_fail_id    = (SELECT id FROM appointment WHERE pet_id = @tx_pet_id AND appointment_date = '2026-12-22 14:00:00.000000');

-- =============================================================================
-- BEFORE STATE (All 3 Scenarios)
-- Expected:
--   - @tx_appt_success_id: status='SCHEDULED', consultation_fee=650.00
--   - @tx_appt_fail_id:    status='SCHEDULED', consultation_fee=650.00
--   - vaccination_record:  1 row ('Anti-Rabies', '2026-10-01')
-- =============================================================================
SELECT '--- INITIAL BEFORE STATE ---' AS step;
SELECT id, pet_id, status, consultation_fee FROM appointment WHERE pet_id = @tx_pet_id ORDER BY id;
SELECT id, pet_id, vaccine_name, vaccination_date FROM vaccination_record WHERE pet_id = @tx_pet_id ORDER BY id;

-- =============================================================================
-- SCENARIO 1: Successful Multi-Record Atomic Workflow (COMMIT)
-- Invariant: appointment transitions SCHEDULED -> COMPLETED (+350.00 fee) AND
--            a matching vaccination_record is inserted in the same transaction.
-- =============================================================================
SELECT '--- SCENARIO 1: SUCCESSFUL COMMIT ---' AS step;
START TRANSACTION;

SELECT id, pet_id, status, consultation_fee
FROM appointment
WHERE id = @tx_appt_success_id
FOR UPDATE;

UPDATE appointment
SET status = 'COMPLETED',
    consultation_fee = consultation_fee + 350.00
WHERE id = @tx_appt_success_id
  AND status = 'SCHEDULED';

SELECT ROW_COUNT() AS write1_changed_rows;

INSERT INTO vaccination_record (pet_id, vaccine_name, vaccination_date)
VALUES (@tx_pet_id, '5-in-1 DHPP Booster', '2026-12-20');

COMMIT;

-- Expected after COMMIT:
--   - @tx_appt_success_id: status='COMPLETED', consultation_fee=1000.00
--   - vaccination_record:  2 rows (including '5-in-1 DHPP Booster', '2026-12-20')
SELECT '--- SCENARIO 1 AFTER COMMIT ---' AS step;
SELECT id, pet_id, status, consultation_fee FROM appointment WHERE id = @tx_appt_success_id;
SELECT id, pet_id, vaccine_name, vaccination_date FROM vaccination_record WHERE pet_id = @tx_pet_id ORDER BY id;

-- =============================================================================
-- SCENARIO 2: Controlled Post-Write Failure & Full Rollback
-- Demonstrates intermediate failure AFTER Write 1 (appointment update) succeeds:
-- Write 2 attempts to insert duplicate ('Anti-Rabies', '2026-10-01'), violating
-- uk_pet_vaccine_date (ERROR 1062). ROLLBACK restores Write 1 cleanly.
-- =============================================================================
SELECT '--- SCENARIO 2: POST-WRITE FAILURE & FULL ROLLBACK ---' AS step;
START TRANSACTION;

SELECT id, pet_id, status, consultation_fee
FROM appointment
WHERE id = @tx_appt_fail_id
FOR UPDATE;

-- Write 1 succeeds inside uncommitted transaction (ROW_COUNT = 1)
UPDATE appointment
SET status = 'COMPLETED',
    consultation_fee = consultation_fee + 350.00
WHERE id = @tx_appt_fail_id
  AND status = 'SCHEDULED';

SELECT ROW_COUNT() AS write1_changed_rows;

-- Verify Write 1 is tentatively modified inside this transaction before Write 2 fails
SELECT id, status, consultation_fee FROM appointment WHERE id = @tx_appt_fail_id;

-- Write 2 fails with ERROR 1062 Duplicate entry for uk_pet_vaccine_date
INSERT INTO vaccination_record (pet_id, vaccine_name, vaccination_date)
VALUES (@tx_pet_id, 'Anti-Rabies', '2026-10-01');

-- Application/script rolls back on error
ROLLBACK;

-- Expected after ROLLBACK:
--   - @tx_appt_fail_id: status='SCHEDULED', consultation_fee=650.00 (Write 1 undone!)
--   - vaccination_record: still 2 rows (no partial/duplicate insert)
SELECT '--- SCENARIO 2 AFTER ROLLBACK ---' AS step;
SELECT id, pet_id, status, consultation_fee FROM appointment WHERE id = @tx_appt_fail_id;
SELECT id, pet_id, vaccine_name, vaccination_date FROM vaccination_record WHERE pet_id = @tx_pet_id ORDER BY id;

-- =============================================================================
-- SCENARIO 3: SAVEPOINT Partial Rollback vs. Full Transaction Rollback
-- Shows:
--   1. Mutation 1 before SAVEPOINT (appointment update)
--   2. SAVEPOINT after_appointment_update
--   3. Mutation 2 after SAVEPOINT (insert 'Savepoint Test Vaccine')
--   4. ROLLBACK TO SAVEPOINT undoes ONLY Mutation 2; Mutation 1 remains visible
--   5. Final ROLLBACK undoes Mutation 1 as well, returning to clean before-state
-- =============================================================================
SELECT '--- SCENARIO 3: SAVEPOINT PARTIAL vs FULL ROLLBACK ---' AS step;
START TRANSACTION;

SELECT id, pet_id, status, consultation_fee
FROM appointment
WHERE id = @tx_appt_fail_id
FOR UPDATE;

-- Mutation 1 (before savepoint)
UPDATE appointment
SET status = 'COMPLETED',
    consultation_fee = consultation_fee + 350.00
WHERE id = @tx_appt_fail_id
  AND status = 'SCHEDULED';

SELECT ROW_COUNT() AS mutation1_changed_rows;

SAVEPOINT after_appointment_update;

-- Mutation 2 (deliberate second mutation after savepoint)
INSERT INTO vaccination_record (pet_id, vaccine_name, vaccination_date)
VALUES (@tx_pet_id, 'Savepoint Test Vaccine', '2026-12-22');

SELECT '--- INSIDE TX: BOTH MUTATIONS VISIBLE ---' AS step;
SELECT id, status, consultation_fee FROM appointment WHERE id = @tx_appt_fail_id;
SELECT id, vaccine_name, vaccination_date FROM vaccination_record WHERE pet_id = @tx_pet_id ORDER BY id;

-- Partial rollback: undoes Mutation 2 only; transaction stays open!
ROLLBACK TO SAVEPOINT after_appointment_update;

SELECT '--- AFTER ROLLBACK TO SAVEPOINT: MUTATION 1 REMAINS, MUTATION 2 UNDONE ---' AS step;
SELECT id, status, consultation_fee FROM appointment WHERE id = @tx_appt_fail_id;
SELECT id, vaccine_name, vaccination_date FROM vaccination_record WHERE pet_id = @tx_pet_id ORDER BY id;

-- Full rollback: ends transaction and undoes Mutation 1 as well
ROLLBACK;

SELECT '--- AFTER FINAL FULL ROLLBACK: ALL CHANGES UNDONE ---' AS step;
SELECT id, status, consultation_fee FROM appointment WHERE id = @tx_appt_fail_id;
SELECT id, vaccine_name, vaccination_date FROM vaccination_record WHERE pet_id = @tx_pet_id ORDER BY id;
