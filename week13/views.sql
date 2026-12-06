-- =============================================================================
-- Course: Information Management 1 (INFOMAN1) & Web Development 2 (WEBDEV2)
-- Milestone: Week 13 — F1: Connected Database Foundation and Views
-- File: views.sql
-- Database: vetclinic_db
-- Author: Geoff Benedict P. Cariño
-- =============================================================================
-- Prerequisite: Run schema.sql and seed.sql first.
-- Notes:
--   - Defines reusable read-only SQL views (not copied tables) over live base tables.
-- =============================================================================

USE vetclinic_db;

-- -----------------------------------------------------------------------------
-- View 1: v_appointment_schedule
--   Multi-table join report connecting appointment, pet, owner, and veterinarian
--   for front-desk scheduling without duplicating owner or pet columns.
-- -----------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------
-- View 2: v_pet_owner_directory
--   Aggregated pet care summary combining pet, owner, appointment billing totals,
--   and vaccination counts. Demonstrates GROUP BY with DISTINCT counts.
-- -----------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------
-- View 3: v_veterinarian_workload
--   Direct GROUP BY summary per veterinarian showing appointment counts and
--   non-cancelled consultation revenue for workload reporting.
-- -----------------------------------------------------------------------------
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
