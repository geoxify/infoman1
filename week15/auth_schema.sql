-- =============================================================================
-- Course: Information Management 1 (INFOMAN1) & Web Development 2 (WEBDEV2)
-- Milestone: Week 15 — F3: Database Accounts and Least Privilege
-- File: auth_schema.sql
-- Database: vetclinic_db
-- Author: Geoff Benedict P. Cariño
-- =============================================================================
-- Prerequisites (in order):
--   1. ../week13/schema.sql
--   2. ../week13/seed.sql
--   3. ../week13/views.sql
--   4. auth_schema.sql (THIS FILE — executed by the schema maintainer, NEVER by vetclinic_app)
-- Notes:
--   - Additive DDL only; preserves all existing Week 13 clinic tables and rows.
--   - Application passwords are stored as adaptive BCrypt hashes (password_hash VARCHAR(100)),
--     never plaintext. No working passwords or hashes are committed in this script.
-- =============================================================================

USE vetclinic_db;

CREATE TABLE IF NOT EXISTS clinic_user (
    id BIGINT NOT NULL AUTO_INCREMENT,
    username VARCHAR(50) NOT NULL,
    password_hash VARCHAR(100) NOT NULL,
    display_name VARCHAR(100) NOT NULL,
    role VARCHAR(30) NOT NULL,
    owner_id BIGINT NULL,
    enabled BOOLEAN NOT NULL DEFAULT TRUE,
    PRIMARY KEY (id),
    CONSTRAINT uk_clinic_user_username UNIQUE (username),
    CONSTRAINT fk_clinic_user_owner FOREIGN KEY (owner_id) REFERENCES owner(id)
        ON UPDATE CASCADE
        ON DELETE SET NULL,
    CONSTRAINT chk_clinic_user_username CHECK (CHAR_LENGTH(TRIM(username)) >= 3),
    CONSTRAINT chk_clinic_user_role CHECK (role IN ('ROLE_MANAGER', 'ROLE_READER', 'ROLE_OWNER'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Sanitized local account provisioning example (execute locally via ClinicUserSeeder
-- using gitignored application-local.properties / environment variables, or replace
-- <BCRYPT_HASH> locally with an encoded BCrypt hash — NEVER commit raw passwords):
--
-- INSERT INTO clinic_user (username, password_hash, display_name, role, owner_id, enabled)
-- VALUES
--   ('clinic_manager', '<BCRYPT_HASH>', 'Clinic Manager (Staff)', 'ROLE_MANAGER', NULL, TRUE),
--   ('clinic_reader',  '<BCRYPT_HASH>', 'Clinic Viewer (Read-Only)', 'ROLE_READER', NULL, TRUE),
--   ('owner_carlos',   '<BCRYPT_HASH>', 'Carlos Mendoza (Owner Portal)', 'ROLE_OWNER', 1, TRUE);
