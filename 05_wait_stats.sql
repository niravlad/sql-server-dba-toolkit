/* Top waits since the last restart, with benign background waits filtered out. Read-only.
   Tells you WHAT the instance is waiting for (CPU, IO, locks, memory grants) before you tune blindly. */
WITH waits AS (
  SELECT wait_type, wait_time_ms, signal_wait_time_ms, waiting_tasks_count,
         100.0 * wait_time_ms / SUM(wait_time_ms) OVER () AS pct
  FROM sys.dm_os_wait_stats
  WHERE waiting_tasks_count > 0
    AND wait_type NOT IN ('SLEEP_TASK','BROKER_TASK_STOP','BROKER_TO_FLUSH','BROKER_EVENTHANDLER','CLR_AUTO_EVENT','CLR_MANUAL_EVENT',
        'CHECKPOINT_QUEUE','DIRTY_PAGE_POLL','DISPATCHER_QUEUE_SEMAPHORE','FT_IFTS_SCHEDULER_IDLE_WAIT','HADR_FILESTREAM_IOMGR_IOCOMPLETION',
        'LAZYWRITER_SLEEP','LOGMGR_QUEUE','REQUEST_FOR_DEADLOCK_SEARCH','SQLTRACE_BUFFER_FLUSH','SQLTRACE_INCREMENTAL_FLUSH_SLEEP',
        'WAITFOR','XE_DISPATCHER_WAIT','XE_TIMER_EVENT','SP_SERVER_DIAGNOSTICS_SLEEP','QDS_PERSIST_TASK_MAIN_LOOP_SLEEP','QDS_ASYNC_QUEUE',
        'SERVER_IDLE_CHECK','PARALLEL_REDO_WORKER_WAIT_WORK','CHKPT','SOS_WORK_DISPATCHER','PWAIT_ALL_COMPONENTS_INITIALIZED','WAIT_XTP_OFFLINE_CKPT_NEW_LOG','SQLTRACE_WAIT_ENTRIES','PREEMPTIVE_OS_FLUSHFILEBUFFERS'))
SELECT TOP (15) wait_type, CAST(pct AS DECIMAL(5,2)) AS pct_of_waits, CAST(wait_time_ms/1000.0 AS DECIMAL(18,1)) AS wait_s,
       CAST(signal_wait_time_ms/1000.0 AS DECIMAL(18,1)) AS signal_wait_s, waiting_tasks_count,
       CASE WHEN wait_type LIKE 'PAGEIOLATCH%' THEN 'Storage reads / missing indexes / memory pressure'
            WHEN wait_type LIKE 'LCK_M_%' THEN 'Blocking: long transactions, missing indexes'
            WHEN wait_type = 'CXPACKET' OR wait_type = 'CXCONSUMER' THEN 'Parallelism: check MAXDOP / cost threshold / stats'
            WHEN wait_type = 'SOS_SCHEDULER_YIELD' THEN 'CPU pressure'
            WHEN wait_type = 'WRITELOG' THEN 'Transaction log write latency'
            WHEN wait_type = 'RESOURCE_SEMAPHORE' THEN 'Memory grants: large sorts/hashes, bad estimates'
            ELSE '' END AS hint
FROM waits ORDER BY wait_time_ms DESC;
