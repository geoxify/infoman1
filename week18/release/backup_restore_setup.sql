-- =============================================================================
-- Course: Information Management 1 (INFOMAN1) & Web Development 2 (WEBDEV2)
-- Milestone: Week 17 — F5: Reproducible Database Release and Handoff
-- File: release/backup_restore_setup.sql (SANITIZED TEMPLATE — NO REAL SECRETS)
-- Author: Geoff Benedict P. Cariño
-- =============================================================================
-- Purpose:
--   Maintainer script provisioning separate, scoped backup and restore accounts
--   plus the new empty restore target database (`vetclinic_restore_check`).
--   Backup/restore privileges are NEVER granted to 'vetclinic_app'@'localhost'.
-- Usage:
--   Substitute <LOCAL_BACKUP_PASSWORD> and <LOCAL_RESTORE_PASSWORD> outside Git
--   before piping to mysql as administrator.
-- =============================================================================

CREATE DATABASE IF NOT EXISTS vetclinic_restore_check
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

CREATE USER IF NOT EXISTS 'vetclinic_backup'@'localhost'
    IDENTIFIED BY '<LOCAL_BACKUP_PASSWORD>';

CREATE USER IF NOT EXISTS 'vetclinic_restore'@'localhost'
    IDENTIFIED BY '<LOCAL_RESTORE_PASSWORD>';

-- Backup account: read-only snapshot privileges on source database vetclinic_db only
GRANT SELECT, SHOW VIEW, LOCK TABLES ON vetclinic_db.*
    TO 'vetclinic_backup'@'localhost';

-- Restore account: schema/data/view restore privileges scoped strictly to vetclinic_restore_check
GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, DROP, ALTER, REFERENCES, INDEX, CREATE VIEW, SHOW VIEW
    ON vetclinic_restore_check.*
    TO 'vetclinic_restore'@'localhost';

SHOW GRANTS FOR 'vetclinic_backup'@'localhost';
SHOW GRANTS FOR 'vetclinic_restore'@'localhost';
