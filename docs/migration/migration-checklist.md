# Migration Checklist

Use this checklist before each migration wave. It is designed for Exchange hybrid mailbox migrations and can also support server replacement or connector migration projects.

## Pre-Migration

- Change record approved with implementation, validation, and rollback steps.
- Stakeholders and service desk notified.
- Migration batch scope reviewed and approved.
- VIP, legal hold, shared mailbox, and application mailbox exceptions identified.
- AD replication is healthy.
- Exchange services are healthy.
- DAG copies are healthy and not backlogged.
- Transport queues are within threshold.
- Certificates are valid through the migration window.
- Mail flow ownership and routing are documented.
- Backups and recovery points meet operational requirements.

## Technical Validation Commands

```powershell
.\scripts\identity\Test-ADReplicationHealth.ps1
.\scripts\health\Invoke-ExchangeHealthCheck.ps1 -IncludeQueues
.\scripts\health\Get-DagReplicationReport.ps1
.\scripts\inventory\Get-ExchangeCertificateInventory.ps1
.\scripts\hybrid\Test-HybridMailFlow.ps1
```

## During Migration

- Monitor mailbox move status at defined intervals.
- Track failed, suspended, and stalled move requests.
- Monitor transport queues.
- Keep support bridge notes tied to timestamps and run IDs.
- Avoid unrelated connector, namespace, or certificate changes during mailbox moves.

```powershell
.\scripts\migration\Get-MailboxMigrationReport.ps1 -BatchName Wave-03
.\scripts\monitoring\Get-ExchangeQueueHealth.ps1
```

## Post-Migration

- Confirm migrated users can access Outlook, OWA, and mobile mail.
- Validate inbound and outbound mail flow.
- Validate shared mailbox and delegation access.
- Validate free/busy and calendar access.
- Confirm no unexpected queue growth.
- Capture report artifacts and attach them to the change record.

## Exit Criteria

- Migration batch is completed or intentionally suspended.
- Known issues are documented with owners.
- Rollback window decision is recorded.
- Reports are stored in the approved evidence location.
- Service desk has the final support note.
