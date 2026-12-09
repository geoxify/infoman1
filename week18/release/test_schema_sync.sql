-- =============================================================================
-- Course: Information Management 1 (INFOMAN1) & Web Development 2 (WEBDEV2)
-- Milestone: Week 16 — F4: Verified Database Integration
-- File: test_schema_sync.sql
-- Target Database: vetclinic_test (disposable JUnit/MySQL verification database)
-- =============================================================================
-- Purpose:
--   Aligns Hibernate-generated `vetclinic_test` tables with `week13/schema.sql`
--   CHECK constraints and `week13/views.sql` SQL reporting views so MySQL
--   constraint and report tests execute against real MySQL rules rather than
--   unchecked Hibernate DDL.
-- Safety:
--   Targets ONLY `vetclinic_test`. Never alters `vetclinic_db` or live records.
-- =============================================================================

USE vetclinic_test;

DROP PROCEDURE IF EXISTS sp_add_check_if_missing;
DELIMITER $$
CREATE PROCEDURE sp_add_check_if_missing(
    IN p_table VARCHAR(64),
    IN p_constraint VARCHAR(64),
    IN p_expr VARCHAR(512)
)
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.TABLE_CONSTRAINTS
        WHERE TABLE_SCHEMA = DATABASE()
          AND TABLE_NAME = p_table
          AND CONSTRAINT_NAME = p_constraint
    ) THEN
        SET @ddl = CONCAT('ALTER TABLE `', p_table, '` ADD CONSTRAINT `', p_constraint, '` CHECK (', p_expr, ')');
        PREPARE stmt FROM @ddl;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
END$$
DELIMITER ;

CALL sp_add_check_if_missing('owner', 'chk_owner_first_name', 'CHAR_LENGTH(TRIM(first_name)) >= 1');
CALL sp_add_check_if_missing('owner', 'chk_owner_last_name', 'CHAR_LENGTH(TRIM(last_name)) >= 1');
CALL sp_add_check_if_missing('owner', 'chk_owner_phone', 'CHAR_LENGTH(TRIM(phone_number)) >= 7');

CALL sp_add_check_if_missing('veterinarian', 'chk_vet_first_name', 'CHAR_LENGTH(TRIM(first_name)) >= 1');
CALL sp_add_check_if_missing('veterinarian', 'chk_vet_last_name', 'CHAR_LENGTH(TRIM(last_name)) >= 1');

CALL sp_add_check_if_missing('pet', 'chk_pet_microchip', 'CHAR_LENGTH(TRIM(microchip_number)) >= 3');
CALL sp_add_check_if_missing('pet', 'chk_pet_name', 'CHAR_LENGTH(TRIM(name)) >= 1');
CALL sp_add_check_if_missing('pet', 'chk_pet_species', 'CHAR_LENGTH(TRIM(species)) >= 1');
CALL sp_add_check_if_missing('pet', 'chk_pet_age', 'age IS NULL OR age >= 0');

CALL sp_add_check_if_missing('appointment', 'chk_appointment_status', "status IN ('SCHEDULED', 'COMPLETED', 'CANCELLED')");
CALL sp_add_check_if_missing('appointment', 'chk_appointment_fee', 'consultation_fee >= 0.00');

CALL sp_add_check_if_missing('vaccination_record', 'chk_vaccine_name', 'CHAR_LENGTH(TRIM(vaccine_name)) >= 1');

DROP PROCEDURE IF EXISTS sp_add_check_if_missing;

CREATE OR REPLACE VIEW v_appointment_schedule AS
SELECT
    a.id AS appointment_id,
    a.appointment_date,
    a.status,
    a.reason_for_visit,
    a.consultation_fee,
    p.id AS pet_id,
    p.microchip_number,
    p.name AS pet_name,
    p.species,
    o.id AS owner_id,
    CONCAT(o.first_name, ' ', o.last_name) AS owner_name,
    o.phone_number AS owner_phone,
    v.id AS veterinarian_id,
    CONCAT(v.first_name, ' ', v.last_name) AS veterinarian_name,
    v.specialization
FROM appointment a
JOIN pet p ON p.id = a.pet_id
LEFT JOIN owner o ON o.id = p.owner_id
JOIN veterinarian v ON v.id = a.veterinarian_id;

CREATE OR REPLACE VIEW v_pet_owner_directory AS
SELECT
    p.id AS pet_id,
    p.microchip_number,
    p.name AS pet_name,
    p.species,
    p.breed,
    p.age,
    o.id AS owner_id,
    CONCAT(o.first_name, ' ', o.last_name) AS owner_name,
    o.phone_number AS owner_phone,
    COALESCE(appt_stats.total_appointments, 0) AS total_appointments,
    COALESCE(appt_stats.total_consultation_fees, 0.00) AS total_consultation_fees,
    COALESCE(vax_stats.total_vaccinations, 0) AS total_vaccinations
FROM pet p
LEFT JOIN owner o ON o.id = p.owner_id
LEFT JOIN (
    SELECT
        pet_id,
        COUNT(*) AS total_appointments,
        SUM(CASE WHEN status <> 'CANCELLED' THEN consultation_fee ELSE 0.00 END) AS total_consultation_fees
    FROM appointment
    GROUP BY pet_id
) appt_stats ON appt_stats.pet_id = p.id
LEFT JOIN (
    SELECT
        pet_id,
        COUNT(*) AS total_vaccinations
    FROM vaccination_record
    GROUP BY pet_id
) vax_stats ON vax_stats.pet_id = p.id;

CREATE OR REPLACE VIEW v_veterinarian_workload AS
SELECT
    v.id AS veterinarian_id,
    CONCAT(v.first_name, ' ', v.last_name) AS veterinarian_name,
    v.specialization,
    v.license_number,
    COUNT(a.id) AS total_appointments,
    SUM(CASE WHEN a.status = 'SCHEDULED' THEN 1 ELSE 0 END) AS scheduled_count,
    COALESCE(SUM(CASE WHEN a.status <> 'CANCELLED' THEN a.consultation_fee ELSE 0.00 END), 0.00) AS total_fee_billed
FROM veterinarian v
LEFT JOIN appointment a ON a.veterinarian_id = v.id
GROUP BY
    v.id,
    v.first_name,
    v.last_name,
    v.specialization,
    v.license_number;

SELECT TABLE_NAME, CONSTRAINT_NAME, CONSTRAINT_TYPE
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'vetclinic_test'
  AND CONSTRAINT_TYPE = 'CHECK'
ORDER BY TABLE_NAME, CONSTRAINT_NAME;
