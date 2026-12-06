-- =============================================================================
-- Course: Information Management 1 (INFOMAN1) & Web Development 2 (WEBDEV2)
-- Milestone: Week 17 — F5: Reproducible Database Release and Handoff
-- File: release/auth_schema.sql (Migration 001 — Week 15 Authentication Table)
-- Author: Geoff Benedict P. Cariño
-- =============================================================================
-- Prerequisite: release/schema.sql must be executed first.
-- Notes:
--   - Additive DDL only; preserves all core clinic tables and rows.
--   - Passwords are stored exclusively as BCrypt hashes (never plaintext).
-- =============================================================================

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
