/* Fragmentation report + generated maintenance commands for the CURRENT database.
   Generates T-SQL only; it does NOT run it. Review, then execute in a maintenance window.
   Common guidance: < 5% leave alone, 5-30% REORGANIZE, > 30% REBUILD; ignore tiny indexes. */
DECLARE @MinPages INT = 1000;
SELECT OBJECT_SCHEMA_NAME(ps.object_id) + '.' + OBJECT_NAME(ps.object_id) AS [table], i.name AS index_name,
       ps.avg_fragmentation_in_percent AS fragmentation_pct, ps.page_count,
       CASE WHEN ps.avg_fragmentation_in_percent > 30 THEN 'REBUILD' ELSE 'REORGANIZE' END AS action,
       'ALTER INDEX ' + QUOTENAME(i.name) + ' ON ' + QUOTENAME(OBJECT_SCHEMA_NAME(ps.object_id)) + '.' + QUOTENAME(OBJECT_NAME(ps.object_id))
         + CASE WHEN ps.avg_fragmentation_in_percent > 30 THEN ' REBUILD WITH (ONLINE = OFF);' ELSE ' REORGANIZE;' END AS command_text
FROM sys.dm_db_index_physical_stats(DB_ID(), NULL, NULL, NULL, 'LIMITED') ps
JOIN sys.indexes i ON i.object_id = ps.object_id AND i.index_id = ps.index_id
WHERE ps.index_id > 0 AND ps.page_count >= @MinPages AND ps.avg_fragmentation_in_percent >= 5
ORDER BY ps.avg_fragmentation_in_percent DESC;
-- ONLINE = ON needs Enterprise/Azure SQL; switch it on where your edition supports it.
