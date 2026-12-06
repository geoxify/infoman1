-- =============================================================================
-- Course: Information Management 1 (INFOMAN1) & Web Development 2 (WEBDEV2)
-- Milestone: Week 17 — F5: Reproducible Database Release and Handoff
-- File: release/access_control.sql (SANITIZED TEMPLATE — NO REAL SECRETS)
-- Author: Geoff Benedict P. Cariño
-- =============================================================================
-- Usage:
--   Replace <TARGET_DB> (default: vetclinic_db), <LOCAL_APP_PASSWORD>, and
--   <LOCAL_REPORT_PASSWORD> in memory or a temporary file OUTSIDE Git before
--   executing as your MySQL administrator.
-- =============================================================================

CREATE USER IF NOT EXISTS 'vetclinic_app'@'localhost'
    IDENTIFIED BY '<LOCAL_APP_PASSWORD>';

CREATE USER IF NOT EXISTS 'vetclinic_report'@'localhost'
    IDENTIFIED BY '<LOCAL_REPORT_PASSWORD>';

-- Runtime application identity: DML-only (no CREATE, ALTER, DROP, INDEX, GRANT)
GRANT SELECT, INSERT, UPDATE, DELETE ON <TARGET_DB>.*
    TO 'vetclinic_app'@'localhost';

-- Read-only reporting identity: SELECT on the 3 SQL views only (zero base-table grants)
GRANT SELECT ON <TARGET_DB>.v_appointment_schedule
    TO 'vetclinic_report'@'localhost';
GRANT SELECT ON <TARGET_DB>.v_pet_owner_directory
    TO 'vetclinic_report'@'localhost';
GRANT SELECT ON <TARGET_DB>.v_veterinarian_workload
    TO 'vetclinic_report'@'localhost';

SHOW GRANTS FOR 'vetclinic_app'@'localhost';
SHOW GRANTS FOR 'vetclinic_report'@'localhost';
