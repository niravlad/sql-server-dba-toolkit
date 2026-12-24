/* Open transactions ordered by age. Long transactions hold locks, block others and stop log truncation. Read-only. */
SELECT s.session_id, s.login_name, s.host_name, s.program_name, DB_NAME(dt.database_id) AS database_name,
       at.transaction_begin_time, DATEDIFF(MINUTE, at.transaction_begin_time, GETDATE()) AS minutes_open,
       s.status, s.open_transaction_count,
       (SELECT TOP 1 t.text FROM sys.dm_exec_connections c CROSS APPLY sys.dm_exec_sql_text(c.most_recent_sql_handle) t
        WHERE c.session_id = s.session_id) AS last_sql
FROM sys.dm_tran_active_transactions at
JOIN sys.dm_tran_session_transactions st ON st.transaction_id = at.transaction_id
JOIN sys.dm_exec_sessions s ON s.session_id = st.session_id
LEFT JOIN sys.dm_tran_database_transactions dt ON dt.transaction_id = at.transaction_id AND dt.database_id <> 32767
WHERE s.is_user_process = 1
ORDER BY at.transaction_begin_time;
