/* SQL Server Backup Quick Check (2016 SP2+). READ ONLY: changes no data or settings.
   Needs: VIEW ANY DATABASE and SELECT on msdb backup/restore history.
   Ages are in minutes. NULL = no such backup recorded in msdb on this server. */
-- shortcut: reads this instance's msdb only; on Availability Groups run it on the replica that takes the backups.
SET NOCOUNT ON;

/* A closed database (AUTO_CLOSE, the Express default) returns NULL for LastGoodCheckDbTime, so open each one first. */
DECLARE @check TABLE (DatabaseName sysname, LastGood datetime);
DECLARE @db sysname, @sql nvarchar(max);
DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT name FROM sys.databases WHERE state_desc = 'ONLINE' AND source_database_id IS NULL;
OPEN c;
FETCH NEXT FROM c INTO @db;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @sql = N'USE ' + QUOTENAME(@db) + N'; SELECT DB_NAME(), CAST(DATABASEPROPERTYEX(DB_NAME(), ''LastGoodCheckDbTime'') AS datetime);';
    BEGIN TRY INSERT @check EXEC (@sql); END TRY
    BEGIN CATCH END CATCH;  /* no access: CHECKDB age stays NULL */
    FETCH NEXT FROM c INTO @db;
END
CLOSE c; DEALLOCATE c;

SELECT d.name AS DatabaseName,
       d.recovery_model_desc AS RecoveryModel,
       d.state_desc AS State,
       DATEDIFF(MINUTE, b.LastFull, GETDATE()) AS FullAgeMin,
       DATEDIFF(MINUTE, b.LastDiff, GETDATE()) AS DiffAgeMin,
       DATEDIFF(MINUTE, b.LastLog,  GETDATE()) AS LogAgeMin,
       b.FullHasChecksum,
       /* Backup written to the same drive letter as the database files (Windows paths). */
       CASE WHEN EXISTS (SELECT 1 FROM sys.master_files f
                         WHERE f.database_id = d.database_id
                           AND b.FullDevice LIKE '[A-Za-z]:%'
                           AND LEFT(f.physical_name, 2) = LEFT(b.FullDevice, 2))
            THEN 1 ELSE 0 END AS BackupOnDataDrive,
       DATEDIFF(DAY, NULLIF((SELECT k.LastGood FROM @check k WHERE k.DatabaseName = d.name), '19000101'),
                GETDATE()) AS CheckDbAgeDays,
       DATEDIFF(DAY, r.LastRestore, GETDATE()) AS RestoreTestAgeDays,
       d.page_verify_option_desc AS PageVerify
FROM sys.databases d
OUTER APPLY (
    SELECT MAX(CASE WHEN s.type = 'D' THEN s.backup_finish_date END) AS LastFull,
           MAX(CASE WHEN s.type = 'I' THEN s.backup_finish_date END) AS LastDiff,
           MAX(CASE WHEN s.type = 'L' THEN s.backup_finish_date END) AS LastLog,
           (SELECT TOP 1 CAST(x.has_backup_checksums AS int) FROM msdb.dbo.backupset x
             WHERE x.database_name = d.name AND x.type = 'D' AND x.is_copy_only = 0
             ORDER BY x.backup_finish_date DESC) AS FullHasChecksum,
           (SELECT TOP 1 m.physical_device_name FROM msdb.dbo.backupset x
             JOIN msdb.dbo.backupmediafamily m ON m.media_set_id = x.media_set_id
             WHERE x.database_name = d.name AND x.type = 'D' AND x.is_copy_only = 0
             ORDER BY x.backup_finish_date DESC) AS FullDevice
    FROM msdb.dbo.backupset s
    WHERE s.database_name = d.name AND s.is_copy_only = 0
      AND s.backup_start_date >= DATEADD(SECOND, -1, d.create_date)  /* skip an older database of the same name; msdb dates have no milliseconds */
) b
/* A restore of this database's backup, under any name, counts as a test. */
OUTER APPLY (
    SELECT MAX(h.restore_date) AS LastRestore
    FROM msdb.dbo.restorehistory h
    JOIN msdb.dbo.backupset s ON s.backup_set_id = h.backup_set_id
    WHERE s.database_name = d.name
) r
WHERE d.name NOT IN ('tempdb', 'model') AND d.source_database_id IS NULL
ORDER BY d.name;
