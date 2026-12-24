/* Top 20 cached statements by total CPU. Start here when "the database is slow". Read-only. */
SELECT TOP (20)
    qs.execution_count,
    CAST(qs.total_worker_time / 1000.0 AS DECIMAL(18,1))                            AS total_cpu_ms,
    CAST(qs.total_worker_time / 1000.0 / NULLIF(qs.execution_count,0) AS DECIMAL(18,2)) AS avg_cpu_ms,
    CAST(qs.total_elapsed_time / 1000.0 / NULLIF(qs.execution_count,0) AS DECIMAL(18,2)) AS avg_elapsed_ms,
    qs.total_logical_reads / NULLIF(qs.execution_count,0)                            AS avg_logical_reads,
    DB_NAME(st.dbid)                                                                 AS database_name,
    SUBSTRING(st.text, qs.statement_start_offset/2 + 1,
        (CASE qs.statement_end_offset WHEN -1 THEN DATALENGTH(st.text) ELSE qs.statement_end_offset END - qs.statement_start_offset)/2 + 1) AS statement_text,
    qp.query_plan
FROM sys.dm_exec_query_stats qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) st
CROSS APPLY sys.dm_exec_query_plan(qs.plan_handle) qp
ORDER BY qs.total_worker_time DESC;
