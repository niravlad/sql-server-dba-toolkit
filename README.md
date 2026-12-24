# SQL Server DBA Toolkit

Seven small, **read-only** diagnostic scripts I use when a SQL Server database is slow, blocked, growing or at risk. Each one answers a single question and is safe to run against production (they only read DMVs and catalog views; the maintenance script *generates* commands but never executes them).

| Script | Question it answers |
|--------|---------------------|
| [01_top_queries_by_cpu.sql](01_top_queries_by_cpu.sql) | Which cached statements consume the most CPU, and what do their plans look like? |
| [02_blocking_chains.sql](02_blocking_chains.sql) | Who is blocking whom right now, and who is the head blocker? |
| [03_missing_and_unused_indexes.sql](03_missing_and_unused_indexes.sql) | Which indexes would help, and which cost writes without ever being read? |
| [04_index_fragmentation_maintenance.sql](04_index_fragmentation_maintenance.sql) | Which indexes are fragmented? Generates `REORGANIZE` / `REBUILD` statements for review. |
| [05_wait_stats.sql](05_wait_stats.sql) | What is the instance actually waiting on (CPU, IO, locks, memory)? |
| [06_database_size_and_backups.sql](06_database_size_and_backups.sql) | How big is each database, and is every one recoverable (full and log backups)? |
| [07_long_running_transactions.sql](07_long_running_transactions.sql) | Which open transactions are old enough to cause blocking or log growth? |

## Usage
```bash
sqlcmd -S <server> -E -C -d <database> -i 05_wait_stats.sql
```
Scripts 03 and 04 work on the current database; the others are instance-wide. Required permission: `VIEW SERVER STATE` (and `VIEW DATABASE STATE` for the per-database views).

## Caveats
- DMV data resets when SQL Server restarts, so "unused" and "missing" index lists need a full business cycle of observation before you act on them.
- Missing-index suggestions ignore write cost and overlap with existing indexes. Treat them as leads, not instructions.
- `ONLINE = ON` for rebuilds needs Enterprise edition or Azure SQL; the generated commands use `OFF` for portability.
- Tested on SQL Server 2019 (LocalDB). Scripts target SQL Server 2016+.

## License
MIT
