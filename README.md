# SQL Server Backup Quick Check

One read-only script that shows, per database, how old your last full, differential and log backups are, the last DBCC CHECKDB and the last restore recorded on the server.

## Use
Open `backup_check.sql` in SSMS and press F5. SQL Server 2016 SP2 or later; needs permission to open all databases and read msdb backup and restore history.

Ages are shown as minutes or days; NULL means nothing is recorded on this server. The output contains database names, so review it before sharing.

Need a client-ready HTML report with findings, actions and your logo? [Get the full version](https://kerempala.gumroad.com/l/nboed) (19 USD).

## Ready-made report

If you need a client-ready HTML report, see [SQL Server Backup Risk Report](https://mkpala.myshopify.com/products/sql-server-backup-risk-report-client-ready-html-for-it-providers-and-dbas) (paid).
