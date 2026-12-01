-- Every ALTER below skips a column that already exists: MySQL commits DDL implicitly, so a run that
-- fails after the ALTER (seen in kenya, 2026-11-30) leaves the columns in place, the startup repair
-- removes the failed schema_version row, and the rerun must not fail on "Duplicate column name".
SET @sql = (SELECT IF(EXISTS(SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'export_jobs' AND COLUMN_NAME = 'heartbeat_at'), 'SELECT 1', 'ALTER TABLE `export_jobs` ADD COLUMN `heartbeat_at` datetime DEFAULT NULL'));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SET @sql = (SELECT IF(EXISTS(SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'export_jobs' AND COLUMN_NAME = 'attempts'), 'SELECT 1', 'ALTER TABLE `export_jobs` ADD COLUMN `attempts` int NOT NULL DEFAULT 0'));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
SET @sql = (SELECT IF(EXISTS(SELECT 1 FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'export_jobs' AND COLUMN_NAME = 'releases'), 'SELECT 1', 'ALTER TABLE `export_jobs` ADD COLUMN `releases` int NOT NULL DEFAULT 0'));
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- jobs left RUNNING by the previous version have no heartbeat; without one, recovery never takes them back.
-- Only rows still without a heartbeat, so a rerun does not reset jobs the new version already picked up.
UPDATE `export_jobs` SET `heartbeat_at` = `started_at`, `attempts` = 1 WHERE `status` = 'RUNNING' AND `heartbeat_at` IS NULL;
