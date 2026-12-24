/* Who is blocking whom right now. Read-only. Run repeatedly while an incident is happening. */
SELECT r.session_id AS blocked_session, r.blocking_session_id AS blocker, r.wait_type, r.wait_time AS wait_ms,
       DB_NAME(r.database_id) AS database_name, s.login_name, s.host_name, s.program_name,
       SUBSTRING(t.text, r.statement_start_offset/2 + 1,
           (CASE r.statement_end_offset WHEN -1 THEN DATALENGTH(t.text) ELSE r.statement_end_offset END - r.statement_start_offset)/2 + 1) AS blocked_statement
FROM sys.dm_exec_requests r
JOIN sys.dm_exec_sessions s ON s.session_id = r.session_id
CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
WHERE r.blocking_session_id <> 0
ORDER BY r.wait_time DESC;

-- Head blockers: sessions that block others but are not blocked themselves
SELECT s.session_id, s.login_name, s.host_name, s.status, s.open_transaction_count, s.last_request_start_time
FROM sys.dm_exec_sessions s
WHERE s.session_id IN (SELECT blocking_session_id FROM sys.dm_exec_requests WHERE blocking_session_id <> 0)
  AND s.session_id NOT IN (SELECT session_id FROM sys.dm_exec_requests WHERE blocking_session_id <> 0);
