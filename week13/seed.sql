-- =============================================================================
-- Course: Information Management 1 (INFOMAN1) & Web Development 2 (WEBDEV2)
-- Milestone: Week 13 — F1: Connected Database Foundation and Views
-- File: seed.sql
-- Database: vetclinic_db
-- Author: Geoff Benedict P. Cariño
-- =============================================================================
-- Prerequisite: Run schema.sql first.
-- Notes:
--   - Inserts fictional, deterministic test records in parent-before-child order.
--   - Preserves the six canonical clinic pets (MC-2026-001 through MC-2026-006)
--     with complete owner links, ages, appointments, and vaccination histories.
-- =============================================================================

USE vetclinic_db;

-- 1. Owners (4 rows)
INSERT INTO owner (id, first_name, last_name, phone_number) VALUES
    (1, 'Carlos', 'Mendoza', '09171234567'),
    (2, 'Maria', 'Santos', '09289876543'),
    (3, 'Geoff', 'Carino', '09185551234'),
    (4, 'Ana', 'Reyes', '09451122334')
ON DUPLICATE KEY UPDATE
    first_name = VALUES(first_name),
    last_name = VALUES(last_name),
    phone_number = VALUES(phone_number);

-- 2. Veterinarians (3 rows)
INSERT INTO veterinarian (id, first_name, last_name, specialization, license_number) VALUES
    (1, 'Dr. Roberto', 'Cruz', 'General Practice & Surgery', 'PRC-VET-2021-0104'),
    (2, 'Dr. Elena', 'Torres', 'Canine & Feline Internal Medicine', 'PRC-VET-2022-0218'),
    (3, 'Dr. Samuel', 'Navarro', 'Avian & Exotic Animals', 'PRC-VET-2023-0355')
ON DUPLICATE KEY UPDATE
    first_name = VALUES(first_name),
    last_name = VALUES(last_name),
    specialization = VALUES(specialization),
    license_number = VALUES(license_number);

-- 3. Pets (6 rows linked to owners 1..4)
INSERT INTO pet (id, microchip_number, name, species, breed, age, owner_id) VALUES
    (1, 'MC-2026-001', 'Bantay', 'Dog', 'Aspin', 4, 1),
    (2, 'MC-2026-002', 'Luna', 'Cat', 'Siamese', 2, 2),
    (3, 'MC-2026-003', 'Milo', 'Dog', 'Golden Retriever', 7, 3),
    (4, 'MC-2026-004', 'Coco', 'Parrot', 'African Grey', 1, 4),
    (5, 'MC-2026-005', 'Max', 'Dog', 'Beagle', 3, 1),
    (6, 'MC-2026-006', 'Bella', 'Cat', 'Persian', 5, 2)
ON DUPLICATE KEY UPDATE
    microchip_number = VALUES(microchip_number),
    name = VALUES(name),
    species = VALUES(species),
    breed = VALUES(breed),
    age = VALUES(age),
    owner_id = VALUES(owner_id);

-- 4. Appointments (6 rows linking pets and veterinarians)
INSERT INTO appointment (id, pet_id, veterinarian_id, appointment_date, reason_for_visit, status, consultation_fee) VALUES
    (1, 1, 1, '2026-10-15 09:00:00.000000', 'Annual Health Checkup & Deworming', 'COMPLETED', 500.00),
    (2, 3, 2, '2026-10-20 14:30:00.000000', 'Limping left hind leg inspection', 'COMPLETED', 850.00),
    (3, 4, 3, '2026-11-05 10:15:00.000000', 'Feather plucking evaluation', 'COMPLETED', 700.00),
    (4, 5, 1, '2026-11-12 11:00:00.000000', 'Post-surgery suture removal follow-up', 'COMPLETED', 450.00),
    (5, 2, 2, '2026-12-10 16:00:00.000000', 'Dental cleaning consultation', 'SCHEDULED', 650.00),
    (6, 6, 2, '2026-12-14 13:30:00.000000', 'Routine wellness screening', 'SCHEDULED', 500.00)
ON DUPLICATE KEY UPDATE
    pet_id = VALUES(pet_id),
    veterinarian_id = VALUES(veterinarian_id),
    appointment_date = VALUES(appointment_date),
    reason_for_visit = VALUES(reason_for_visit),
    status = VALUES(status),
    consultation_fee = VALUES(consultation_fee);

-- 5. Vaccination Records (6 rows linked to pets)
INSERT INTO vaccination_record (id, pet_id, vaccine_name, vaccination_date) VALUES
    (1, 1, 'Anti-Rabies', '2026-05-10'),
    (2, 1, '5-in-1 DHPP', '2026-06-15'),
    (3, 2, 'FVRCP Core', '2026-04-22'),
    (4, 3, 'Anti-Rabies', '2026-07-01'),
    (5, 5, 'Bordetella', '2026-08-14'),
    (6, 6, 'Anti-Rabies', '2026-09-03')
ON DUPLICATE KEY UPDATE
    pet_id = VALUES(pet_id),
    vaccine_name = VALUES(vaccine_name),
    vaccination_date = VALUES(vaccination_date);
