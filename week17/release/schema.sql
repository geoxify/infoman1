-- =============================================================================
-- Course: Information Management 1 (INFOMAN1) & Web Development 2 (WEBDEV2)
-- Milestone: Week 17 — F5: Reproducible Database Release and Handoff
-- File: release/schema.sql
-- Author: Geoff Benedict P. Cariño
-- =============================================================================
-- Execution order:
--   1. Create target database (e.g. CREATE DATABASE IF NOT EXISTS vetclinic_db ...)
--   2. release/schema.sql      (THIS FILE — 5 core normalized clinic tables)
--   3. release/auth_schema.sql (Migration 001 — clinic_user table)
--   4. release/seed.sql        (Fictional deterministic baseline dataset)
--   5. release/views.sql       (3 SQL reporting views)
--   6. release/access_control.sql (Sanitized least-privilege grants)
-- Notes:
--   - Does NOT hardcode USE <db> or execute DROP DATABASE so a maintainer can
--     install cleanly into any designated empty target database.
--   - Matches WEBDEV2 `week17` JPA entities (`spring.jpa.hibernate.ddl-auto=none`).
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Parent Table: owner
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS owner (
    id BIGINT NOT NULL AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    phone_number VARCHAR(20) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT chk_owner_first_name CHECK (CHAR_LENGTH(TRIM(first_name)) >= 1),
    CONSTRAINT chk_owner_last_name CHECK (CHAR_LENGTH(TRIM(last_name)) >= 1),
    CONSTRAINT chk_owner_phone CHECK (CHAR_LENGTH(TRIM(phone_number)) >= 7)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- -----------------------------------------------------------------------------
-- 2. Parent Table: veterinarian
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS veterinarian (
    id BIGINT NOT NULL AUTO_INCREMENT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    specialization VARCHAR(100) NOT NULL,
    license_number VARCHAR(40) NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uk_veterinarian_license UNIQUE (license_number),
    CONSTRAINT chk_vet_first_name CHECK (CHAR_LENGTH(TRIM(first_name)) >= 1),
    CONSTRAINT chk_vet_last_name CHECK (CHAR_LENGTH(TRIM(last_name)) >= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- -----------------------------------------------------------------------------
-- 3. Child Table: pet (N:1 with owner)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS pet (
    id BIGINT NOT NULL AUTO_INCREMENT,
    microchip_number VARCHAR(50) NOT NULL,
    name VARCHAR(100) NOT NULL,
    species VARCHAR(50) NOT NULL,
    breed VARCHAR(100) NULL,
    age INT NULL,
    owner_id BIGINT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uk_pet_microchip UNIQUE (microchip_number),
    CONSTRAINT fk_pet_owner FOREIGN KEY (owner_id) REFERENCES owner(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_pet_microchip CHECK (CHAR_LENGTH(TRIM(microchip_number)) >= 3),
    CONSTRAINT chk_pet_name CHECK (CHAR_LENGTH(TRIM(name)) >= 1),
    CONSTRAINT chk_pet_species CHECK (CHAR_LENGTH(TRIM(species)) >= 1),
    CONSTRAINT chk_pet_age CHECK (age IS NULL OR age >= 0)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- -----------------------------------------------------------------------------
-- 4. Association Table: appointment (resolves M:N between pet and veterinarian)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS appointment (
    id BIGINT NOT NULL AUTO_INCREMENT,
    pet_id BIGINT NOT NULL,
    veterinarian_id BIGINT NOT NULL,
    appointment_date DATETIME(6) NOT NULL,
    reason_for_visit VARCHAR(255) NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'SCHEDULED',
    consultation_fee DECIMAL(10, 2) NOT NULL DEFAULT 500.00,
    PRIMARY KEY (id),
    CONSTRAINT uk_pet_vet_datetime UNIQUE (pet_id, veterinarian_id, appointment_date),
    CONSTRAINT fk_appointment_pet FOREIGN KEY (pet_id) REFERENCES pet(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT fk_appointment_veterinarian FOREIGN KEY (veterinarian_id) REFERENCES veterinarian(id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,
    CONSTRAINT chk_appointment_status CHECK (status IN ('SCHEDULED', 'COMPLETED', 'CANCELLED')),
    CONSTRAINT chk_appointment_fee CHECK (consultation_fee >= 0.00)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- -----------------------------------------------------------------------------
-- 5. Dependent Table: vaccination_record (1:N from pet)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS vaccination_record (
    id BIGINT NOT NULL AUTO_INCREMENT,
    pet_id BIGINT NOT NULL,
    vaccine_name VARCHAR(100) NOT NULL,
    vaccination_date DATE NOT NULL,
    PRIMARY KEY (id),
    CONSTRAINT uk_pet_vaccine_date UNIQUE (pet_id, vaccine_name, vaccination_date),
    CONSTRAINT fk_vaccination_pet FOREIGN KEY (pet_id) REFERENCES pet(id)
        ON UPDATE CASCADE
        ON DELETE CASCADE,
    CONSTRAINT chk_vaccine_name CHECK (CHAR_LENGTH(TRIM(vaccine_name)) >= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
