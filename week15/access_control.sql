-- =============================================================================
-- Course: Information Management 1 (INFOMAN1) & Web Development 2 (WEBDEV2)
-- Milestone: Week 15 — F3: Database Accounts and Least Privilege
-- File: access_control.sql (SANITIZED TEMPLATE — NO REAL SECRETS COMMITTED)
-- Database: vetclinic_db (and disposable vetclinic_priv_test for DDL denial proof)
-- Author: Geoff Benedict P. Cariño
-- =============================================================================
-- IMPORTANT SECURITY NOTICE:
--   Do NOT execute this file with literal '<LOCAL_APP_PASSWORD>' or '<LOCAL_REPORT_PASSWORD>'.
--   Before running locally as your MySQL administrator (e.g. root@localhost):
--     1. Copy this template to a temporary directory outside the Git repository, OR
--        substitute tokens in memory via PowerShell / sed before piping to mysql.
--     2. Generate strong unique local passwords for each account.
--     3. Delete any temporary file containing real credentials immediately after execution.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. Account Provisioning (CREATE USER IF NOT EXISTS preserves existing accounts)
--    Both identities are strictly host-bound to 'localhost' (no '@'%' wildcard).
-- -----------------------------------------------------------------------------
CREATE USER IF NOT EXISTS 'vetclinic_app'@'localhost'
    IDENTIFIED BY '<LOCAL_APP_PASSWORD>';

CREATE USER IF NOT EXISTS 'vetclinic_report'@'localhost'
    IDENTIFIED BY '<LOCAL_REPORT_PASSWORD>';

-- -----------------------------------------------------------------------------
-- 2. Least-Privilege Grants
--    a) Application runtime identity ('vetclinic_app'@'localhost'):
--       DML only on vetclinic_db.* — NO CREATE, ALTER, DROP, INDEX, SHOW VIEW,
--       GRANT OPTION, or global administrative privileges.
-- -----------------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE, DELETE ON vetclinic_db.*
    TO 'vetclinic_app'@'localhost';

--    b) Read-only reporting identity ('vetclinic_report'@'localhost'):
--       SELECT ONLY on the three approved SQL reporting views in vetclinic_db.
--       Zero privileges on underlying base tables (owner, pet, veterinarian,
--       appointment, vaccination_record, clinic_user).
-- -----------------------------------------------------------------------------
GRANT SELECT ON vetclinic_db.v_appointment_schedule
    TO 'vetclinic_report'@'localhost';
GRANT SELECT ON vetclinic_db.v_pet_owner_directory
    TO 'vetclinic_report'@'localhost';
GRANT SELECT ON vetclinic_db.v_veterinarian_workload
    TO 'vetclinic_report'@'localhost';

-- -----------------------------------------------------------------------------
-- 3. Disposable Test Database for Runtime DDL Denial Verification
--    Grants DML-only (SELECT, INSERT, UPDATE, DELETE) so attempting CREATE TABLE
--    as 'vetclinic_app'@'localhost' is safely tested and denied without touching
--    vetclinic_db.
-- -----------------------------------------------------------------------------
CREATE DATABASE IF NOT EXISTS vetclinic_priv_test
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;

CREATE TABLE IF NOT EXISTS vetclinic_priv_test.probe_item (
    id INT NOT NULL AUTO_INCREMENT,
    label VARCHAR(50) NOT NULL,
    PRIMARY KEY (id)
) ENGINE=InnoDB;

GRANT SELECT, INSERT, UPDATE, DELETE ON vetclinic_priv_test.*
    TO 'vetclinic_app'@'localhost';

-- -----------------------------------------------------------------------------
-- 4. Inspect Grants & View Security Context (Run as Administrator)
-- -----------------------------------------------------------------------------
SHOW GRANTS FOR 'vetclinic_app'@'localhost';
SHOW GRANTS FOR 'vetclinic_report'@'localhost';
SHOW CREATE VIEW vetclinic_db.v_appointment_schedule;
SHOW CREATE VIEW vetclinic_db.v_pet_owner_directory;
SHOW CREATE VIEW vetclinic_db.v_veterinarian_workload;

-- -----------------------------------------------------------------------------
-- 5. REVOKE & RESTORE Verification Sequence (Run as Administrator between
--    vetclinic_report client sessions)
-- -----------------------------------------------------------------------------
-- Step A (Admin revokes SELECT on v_appointment_schedule):
--   REVOKE SELECT ON vetclinic_db.v_appointment_schedule FROM 'vetclinic_report'@'localhost';
--   SHOW GRANTS FOR 'vetclinic_report'@'localhost';
--
-- Step B (Reconnect as 'vetclinic_report'@'localhost' -> SELECT is now DENIED):
--   SELECT COUNT(*) FROM vetclinic_db.v_appointment_schedule;
--   -- Expected: ERROR 1142 (42000): SELECT command denied to user 'vetclinic_report'@'localhost'
--
-- Step C (Admin restores ONLY the intended SELECT grant):
--   GRANT SELECT ON vetclinic_db.v_appointment_schedule TO 'vetclinic_report'@'localhost';
--   SHOW GRANTS FOR 'vetclinic_report'@'localhost';
--
-- Step D (Reconnect as 'vetclinic_report'@'localhost' -> SELECT succeeds again):
--   SELECT appointment_id, pet_name, owner_name, veterinarian_name, status
--   FROM vetclinic_db.v_appointment_schedule
--   ORDER BY appointment_id;
