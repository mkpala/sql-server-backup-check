# SQL Server Backup Quick Check

One read-only script that shows, per database, how old your last full, differential and log backups are, the last DBCC CHECKDB and the last restore recorded on the server.

## Use
Open `backup_check.sql` in SSMS and press F5. SQL Server 2016 SP2 or later; needs permission to open all databases and read msdb backup and restore history.

Ages are shown as minutes or days; NULL means nothing is recorded on this server. The output contains database names, so review it before sharing.

Need a client-ready HTML report with findings, actions and your logo? [Get the full version](https://kerempala.gumroad.com/l/nboed) (19 USD), or [buy it with a bank transfer](https://mkpala.myshopify.com/products/sql-server-backup-risk-report-client-ready-html-for-it-providers-and-dbas) (980 TRY).

## Scope & Limitations
This script is a **fast day-1 handover triage**, not proof of recoverability:
- It reads `msdb` metadata only — it **cannot** prove that backup files exist on disk, are uncorrupted, or can be restored within your RTO/RPO.
- Real verification requires **testing actual restores** (or continuous log shipping / automated restore jobs). See [SQL Server Science — Proving the Restore](https://www.sqlserverscience.com/series/proving-the-restore/) for a thorough guide.
