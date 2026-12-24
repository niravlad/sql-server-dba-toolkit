/* Capacity + recoverability overview for every database. Read-only. */
SELECT d.name, d.state_desc, d.recovery_model_desc,
       CAST(SUM(CASE WHEN f.type = 0 THEN f.size END) * 8.0 / 1024 AS DECIMAL(18,1)) AS data_mb,
       CAST(SUM(CASE WHEN f.type = 1 THEN f.size END) * 8.0 / 1024 AS DECIMAL(18,1)) AS log_mb,
       MAX(CASE WHEN b.type = 'D' THEN b.backup_finish_date END) AS last_full_backup,
       MAX(CASE WHEN b.type = 'L' THEN b.backup_finish_date END) AS last_log_backup,
       CASE WHEN MAX(CASE WHEN b.type = 'D' THEN b.backup_finish_date END) IS NULL THEN 'NO FULL BACKUP'
            WHEN MAX(CASE WHEN b.type = 'D' THEN b.backup_finish_date END) < DATEADD(DAY,-7,GETDATE()) THEN 'FULL BACKUP OLDER THAN 7 DAYS'
            WHEN d.recovery_model_desc = 'FULL' AND ISNULL(MAX(CASE WHEN b.type = 'L' THEN b.backup_finish_date END),'19000101') < DATEADD(DAY,-1,GETDATE())
                 THEN 'FULL RECOVERY BUT NO RECENT LOG BACKUP' ELSE 'ok' END AS backup_status
FROM sys.databases d
JOIN sys.master_files f ON f.database_id = d.database_id
LEFT JOIN msdb.dbo.backupset b ON b.database_name = d.name
WHERE d.database_id > 4
GROUP BY d.name, d.state_desc, d.recovery_model_desc
ORDER BY data_mb DESC;
