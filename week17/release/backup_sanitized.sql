-- MySQL dump 10.13  Distrib 26.7.0, for Win64 (x86_64)
--
-- Host: localhost    Database: vetclinic_db
-- ------------------------------------------------------
-- Server version	26.7.0

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `appointment`
--

DROP TABLE IF EXISTS `appointment`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `appointment` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `pet_id` bigint NOT NULL,
  `veterinarian_id` bigint NOT NULL,
  `appointment_date` datetime(6) NOT NULL,
  `reason_for_visit` varchar(255) NOT NULL,
  `status` varchar(30) NOT NULL DEFAULT 'SCHEDULED',
  `consultation_fee` decimal(10,2) NOT NULL DEFAULT '500.00',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_pet_vet_datetime` (`pet_id`,`veterinarian_id`,`appointment_date`),
  KEY `fk_appointment_veterinarian` (`veterinarian_id`),
  CONSTRAINT `fk_appointment_pet` FOREIGN KEY (`pet_id`) REFERENCES `pet` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `fk_appointment_veterinarian` FOREIGN KEY (`veterinarian_id`) REFERENCES `veterinarian` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `chk_appointment_fee` CHECK ((`consultation_fee` >= 0.00)),
  CONSTRAINT `chk_appointment_status` CHECK ((`status` in (_cp850'SCHEDULED',_cp850'COMPLETED',_cp850'CANCELLED')))
) ENGINE=InnoDB AUTO_INCREMENT=14 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `appointment`
--

/*!40000 ALTER TABLE `appointment` DISABLE KEYS */;
INSERT INTO `appointment` VALUES (1,1,1,'2026-10-15 09:00:00.000000','Annual Health Checkup & Deworming','COMPLETED',500.00),(2,3,2,'2026-10-20 14:30:00.000000','Limping left hind leg inspection','COMPLETED',850.00),(3,4,3,'2026-11-05 10:15:00.000000','Feather plucking evaluation','COMPLETED',700.00),(4,5,1,'2026-11-12 11:00:00.000000','Post-surgery suture removal follow-up','COMPLETED',450.00),(5,2,2,'2026-12-10 16:00:00.000000','Dental cleaning consultation','SCHEDULED',650.00),(6,6,2,'2026-12-14 13:30:00.000000','Routine wellness screening','SCHEDULED',500.00);
/*!40000 ALTER TABLE `appointment` ENABLE KEYS */;

--
-- Table structure for table `clinic_user`
--

DROP TABLE IF EXISTS `clinic_user`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `clinic_user` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `username` varchar(50) NOT NULL,
  `password_hash` varchar(100) NOT NULL,
  `display_name` varchar(100) NOT NULL,
  `role` varchar(30) NOT NULL,
  `owner_id` bigint DEFAULT NULL,
  `enabled` tinyint(1) NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_clinic_user_username` (`username`),
  KEY `fk_clinic_user_owner` (`owner_id`),
  CONSTRAINT `fk_clinic_user_owner` FOREIGN KEY (`owner_id`) REFERENCES `owner` (`id`) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT `chk_clinic_user_role` CHECK ((`role` in (_cp850'ROLE_MANAGER',_cp850'ROLE_READER',_cp850'ROLE_OWNER'))),
  CONSTRAINT `chk_clinic_user_username` CHECK ((char_length(trim(`username`)) >= 3))
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `clinic_user`
--

/*!40000 ALTER TABLE `clinic_user` DISABLE KEYS */;
INSERT INTO `clinic_user` VALUES (1,'clinic_manager','<SANITIZED_BCRYPT_HASH>','Clinic Manager (Staff)','ROLE_MANAGER',NULL,1),(2,'clinic_reader','<SANITIZED_BCRYPT_HASH>','Clinic Viewer (Read-Only)','ROLE_READER',NULL,1),(3,'owner_carlos','<SANITIZED_BCRYPT_HASH>','Carlos Mendoza (Owner Portal)','ROLE_OWNER',1,1);
/*!40000 ALTER TABLE `clinic_user` ENABLE KEYS */;

--
-- Table structure for table `owner`
--

DROP TABLE IF EXISTS `owner`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `owner` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `first_name` varchar(50) NOT NULL,
  `last_name` varchar(50) NOT NULL,
  `phone_number` varchar(20) NOT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `chk_owner_first_name` CHECK ((char_length(trim(`first_name`)) >= 1)),
  CONSTRAINT `chk_owner_last_name` CHECK ((char_length(trim(`last_name`)) >= 1)),
  CONSTRAINT `chk_owner_phone` CHECK ((char_length(trim(`phone_number`)) >= 7))
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `owner`
--

/*!40000 ALTER TABLE `owner` DISABLE KEYS */;
INSERT INTO `owner` VALUES (1,'Carlos','Mendoza','09171234567'),(2,'Maria','Santos','09289876543'),(3,'Geoff','Carino','09185551234'),(4,'Ana','Reyes','09451122334');
/*!40000 ALTER TABLE `owner` ENABLE KEYS */;

--
-- Table structure for table `pet`
--

DROP TABLE IF EXISTS `pet`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `pet` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `microchip_number` varchar(50) NOT NULL,
  `name` varchar(100) NOT NULL,
  `species` varchar(50) NOT NULL,
  `breed` varchar(100) DEFAULT NULL,
  `age` int DEFAULT NULL,
  `owner_id` bigint DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_pet_microchip` (`microchip_number`),
  KEY `fk_pet_owner` (`owner_id`),
  CONSTRAINT `fk_pet_owner` FOREIGN KEY (`owner_id`) REFERENCES `owner` (`id`) ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT `chk_pet_age` CHECK (((`age` is null) or (`age` >= 0))),
  CONSTRAINT `chk_pet_microchip` CHECK ((char_length(trim(`microchip_number`)) >= 3)),
  CONSTRAINT `chk_pet_name` CHECK ((char_length(trim(`name`)) >= 1)),
  CONSTRAINT `chk_pet_species` CHECK ((char_length(trim(`species`)) >= 1))
) ENGINE=InnoDB AUTO_INCREMENT=13 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `pet`
--

/*!40000 ALTER TABLE `pet` DISABLE KEYS */;
INSERT INTO `pet` VALUES (1,'MC-2026-001','Bantay','Dog','Aspin',4,1),(2,'MC-2026-002','Luna','Cat','Siamese',2,2),(3,'MC-2026-003','Milo','Dog','Golden Retriever',7,3),(4,'MC-2026-004','Coco','Parrot','African Grey',1,4),(5,'MC-2026-005','Max','Dog','Beagle',3,1),(6,'MC-2026-006','Bella','Cat','Persian',5,2);
/*!40000 ALTER TABLE `pet` ENABLE KEYS */;

--
-- Temporary view structure for view `v_appointment_schedule`
--

DROP TABLE IF EXISTS `v_appointment_schedule`;
/*!50001 DROP VIEW IF EXISTS `v_appointment_schedule`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_appointment_schedule` AS SELECT 
 1 AS `appointment_id`,
 1 AS `appointment_date`,
 1 AS `status`,
 1 AS `reason_for_visit`,
 1 AS `consultation_fee`,
 1 AS `pet_id`,
 1 AS `microchip_number`,
 1 AS `pet_name`,
 1 AS `species`,
 1 AS `owner_id`,
 1 AS `owner_name`,
 1 AS `owner_phone`,
 1 AS `veterinarian_id`,
 1 AS `veterinarian_name`,
 1 AS `specialization`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_pet_owner_directory`
--

DROP TABLE IF EXISTS `v_pet_owner_directory`;
/*!50001 DROP VIEW IF EXISTS `v_pet_owner_directory`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_pet_owner_directory` AS SELECT 
 1 AS `pet_id`,
 1 AS `microchip_number`,
 1 AS `pet_name`,
 1 AS `species`,
 1 AS `breed`,
 1 AS `age`,
 1 AS `owner_id`,
 1 AS `owner_name`,
 1 AS `owner_phone`,
 1 AS `total_appointments`,
 1 AS `total_consultation_fees`,
 1 AS `total_vaccinations`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_veterinarian_workload`
--

DROP TABLE IF EXISTS `v_veterinarian_workload`;
/*!50001 DROP VIEW IF EXISTS `v_veterinarian_workload`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_veterinarian_workload` AS SELECT 
 1 AS `veterinarian_id`,
 1 AS `veterinarian_name`,
 1 AS `specialization`,
 1 AS `license_number`,
 1 AS `total_appointments`,
 1 AS `scheduled_count`,
 1 AS `total_fee_billed`*/;
SET character_set_client = @saved_cs_client;

--
-- Table structure for table `vaccination_record`
--

DROP TABLE IF EXISTS `vaccination_record`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `vaccination_record` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `pet_id` bigint NOT NULL,
  `vaccine_name` varchar(100) NOT NULL,
  `vaccination_date` date NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_pet_vaccine_date` (`pet_id`,`vaccine_name`,`vaccination_date`),
  CONSTRAINT `fk_vaccination_pet` FOREIGN KEY (`pet_id`) REFERENCES `pet` (`id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `chk_vaccine_name` CHECK ((char_length(trim(`vaccine_name`)) >= 1))
) ENGINE=InnoDB AUTO_INCREMENT=15 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `vaccination_record`
--

/*!40000 ALTER TABLE `vaccination_record` DISABLE KEYS */;
INSERT INTO `vaccination_record` VALUES (2,1,'5-in-1 DHPP','2026-06-15'),(1,1,'Anti-Rabies','2026-05-10'),(3,2,'FVRCP Core','2026-04-22'),(4,3,'Anti-Rabies','2026-07-01'),(5,5,'Bordetella','2026-08-14'),(6,6,'Anti-Rabies','2026-09-03');
/*!40000 ALTER TABLE `vaccination_record` ENABLE KEYS */;

--
-- Table structure for table `veterinarian`
--

DROP TABLE IF EXISTS `veterinarian`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `veterinarian` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `first_name` varchar(50) NOT NULL,
  `last_name` varchar(50) NOT NULL,
  `specialization` varchar(100) NOT NULL,
  `license_number` varchar(40) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_veterinarian_license` (`license_number`),
  CONSTRAINT `chk_vet_first_name` CHECK ((char_length(trim(`first_name`)) >= 1)),
  CONSTRAINT `chk_vet_last_name` CHECK ((char_length(trim(`last_name`)) >= 1))
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `veterinarian`
--

/*!40000 ALTER TABLE `veterinarian` DISABLE KEYS */;
INSERT INTO `veterinarian` VALUES (1,'Dr. Roberto','Cruz','General Practice & Surgery','PRC-VET-2021-0104'),(2,'Dr. Elena','Torres','Canine & Feline Internal Medicine','PRC-VET-2022-0218'),(3,'Dr. Samuel','Navarro','Avian & Exotic Animals','PRC-VET-2023-0355');
/*!40000 ALTER TABLE `veterinarian` ENABLE KEYS */;

--
-- Final view structure for view `v_appointment_schedule`
--

/*!50001 DROP VIEW IF EXISTS `v_appointment_schedule`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 SQL SECURITY DEFINER */
/*!50001 VIEW `v_appointment_schedule` AS select `a`.`id` AS `appointment_id`,`a`.`appointment_date` AS `appointment_date`,`a`.`status` AS `status`,`a`.`reason_for_visit` AS `reason_for_visit`,`a`.`consultation_fee` AS `consultation_fee`,`p`.`id` AS `pet_id`,`p`.`microchip_number` AS `microchip_number`,`p`.`name` AS `pet_name`,`p`.`species` AS `species`,`o`.`id` AS `owner_id`,concat(`o`.`first_name`,' ',`o`.`last_name`) AS `owner_name`,`o`.`phone_number` AS `owner_phone`,`v`.`id` AS `veterinarian_id`,concat(`v`.`first_name`,' ',`v`.`last_name`) AS `veterinarian_name`,`v`.`specialization` AS `specialization` from (((`appointment` `a` join `pet` `p` on((`p`.`id` = `a`.`pet_id`))) left join `owner` `o` on((`o`.`id` = `p`.`owner_id`))) join `veterinarian` `v` on((`v`.`id` = `a`.`veterinarian_id`))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_pet_owner_directory`
--

/*!50001 DROP VIEW IF EXISTS `v_pet_owner_directory`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 SQL SECURITY DEFINER */
/*!50001 VIEW `v_pet_owner_directory` AS select `p`.`id` AS `pet_id`,`p`.`microchip_number` AS `microchip_number`,`p`.`name` AS `pet_name`,`p`.`species` AS `species`,`p`.`breed` AS `breed`,`p`.`age` AS `age`,`o`.`id` AS `owner_id`,concat(`o`.`first_name`,' ',`o`.`last_name`) AS `owner_name`,`o`.`phone_number` AS `owner_phone`,coalesce(`appt_stats`.`total_appointments`,0) AS `total_appointments`,coalesce(`appt_stats`.`total_consultation_fees`,0.00) AS `total_consultation_fees`,coalesce(`vax_stats`.`total_vaccinations`,0) AS `total_vaccinations` from (((`pet` `p` left join `owner` `o` on((`o`.`id` = `p`.`owner_id`))) left join (select `appointment`.`pet_id` AS `pet_id`,count(0) AS `total_appointments`,sum((case when (`appointment`.`status` <> 'CANCELLED') then `appointment`.`consultation_fee` else 0.00 end)) AS `total_consultation_fees` from `appointment` group by `appointment`.`pet_id`) `appt_stats` on((`appt_stats`.`pet_id` = `p`.`id`))) left join (select `vaccination_record`.`pet_id` AS `pet_id`,count(0) AS `total_vaccinations` from `vaccination_record` group by `vaccination_record`.`pet_id`) `vax_stats` on((`vax_stats`.`pet_id` = `p`.`id`))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_veterinarian_workload`
--

/*!50001 DROP VIEW IF EXISTS `v_veterinarian_workload`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 SQL SECURITY DEFINER */
/*!50001 VIEW `v_veterinarian_workload` AS select `v`.`id` AS `veterinarian_id`,concat(`v`.`first_name`,' ',`v`.`last_name`) AS `veterinarian_name`,`v`.`specialization` AS `specialization`,`v`.`license_number` AS `license_number`,count(`a`.`id`) AS `total_appointments`,sum((case when (`a`.`status` = 'SCHEDULED') then 1 else 0 end)) AS `scheduled_count`,coalesce(sum((case when (`a`.`status` <> 'CANCELLED') then `a`.`consultation_fee` else 0.00 end)),0.00) AS `total_fee_billed` from (`veterinarian` `v` left join `appointment` `a` on((`a`.`veterinarian_id` = `v`.`id`))) group by `v`.`id`,`v`.`first_name`,`v`.`last_name`,`v`.`specialization`,`v`.`license_number` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-06 21:13:20
