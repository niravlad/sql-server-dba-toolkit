/* Index review for the CURRENT database. Read-only: it only suggests, you decide.
   Missing-index DMVs reset on restart and ignore write cost: validate before creating anything. */
-- 1) Missing indexes ranked by estimated benefit
SELECT TOP (20)
    CAST(s.avg_total_user_cost * s.avg_user_impact * (s.user_seeks + s.user_scans) AS DECIMAL(18,0)) AS improvement_measure,
    d.statement AS [table], d.equality_columns, d.inequality_columns, d.included_columns, s.user_seeks, s.user_scans,
    'CREATE INDEX IX_' + REPLACE(REPLACE(REPLACE(PARSENAME(d.statement,1),'[',''),']',''),' ','') + '_' + CAST(g.index_group_handle AS VARCHAR(10))
      + ' ON ' + d.statement + ' (' + ISNULL(d.equality_columns,'') + CASE WHEN d.equality_columns IS NOT NULL AND d.inequality_columns IS NOT NULL THEN ',' ELSE '' END
      + ISNULL(d.inequality_columns,'') + ')' + ISNULL(' INCLUDE (' + d.included_columns + ')','') AS suggested_ddl
FROM sys.dm_db_missing_index_group_stats s
JOIN sys.dm_db_missing_index_groups g ON g.index_group_handle = s.group_handle
JOIN sys.dm_db_missing_index_details d ON d.index_handle = g.index_handle
WHERE d.database_id = DB_ID()
ORDER BY improvement_measure DESC;

-- 2) Indexes that cost writes but are never read (candidates to drop after a full business cycle of observation)
SELECT OBJECT_SCHEMA_NAME(i.object_id) + '.' + OBJECT_NAME(i.object_id) AS [table], i.name AS index_name,
       ISNULL(u.user_updates,0) AS writes, ISNULL(u.user_seeks + u.user_scans + u.user_lookups,0) AS reads
FROM sys.indexes i
LEFT JOIN sys.dm_db_index_usage_stats u ON u.object_id = i.object_id AND u.index_id = i.index_id AND u.database_id = DB_ID()
WHERE OBJECTPROPERTY(i.object_id,'IsUserTable') = 1 AND i.type_desc = 'NONCLUSTERED'
  AND i.is_primary_key = 0 AND i.is_unique = 0 AND i.is_unique_constraint = 0
  AND ISNULL(u.user_seeks + u.user_scans + u.user_lookups,0) = 0
ORDER BY writes DESC;
