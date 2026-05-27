# Maintenance Window Procedure

This procedure describes operational discipline for Exchange maintenance such as patching, server replacement, certificate updates, or connector changes.

## Before the Window

- Confirm change approval and maintenance window timing.
- Confirm support bridge, stakeholders, and escalation contacts.
- Confirm current backups and recovery expectations.
- Run pre-checks:

  ```powershell
  .\scripts\identity\Test-ADReplicationHealth.ps1
  .\scripts\health\Invoke-ExchangeHealthCheck.ps1 -IncludeQueues
  .\scripts\health\Get-DagReplicationReport.ps1
  .\scripts\inventory\Get-ExchangeCertificateInventory.ps1
  ```

- Save reports to the approved evidence location.
- Confirm no unrelated changes are planned against DNS, certificates, connectors, or mail gateway policy.

## During the Window

- Place affected Exchange server into the organization's approved maintenance mode process.
- Confirm active database copies are moved if required.
- Confirm transport queues are drained or redirected as appropriate.
- Apply the planned change.
- Record timestamps and commands in the change notes.
- Monitor service health and queue status.

## After the Change

Run post-checks:

```powershell
.\scripts\monitoring\Get-ExchangeServiceHealth.ps1
.\scripts\health\Get-DagReplicationReport.ps1
.\scripts\monitoring\Get-ExchangeQueueHealth.ps1
.\scripts\hybrid\Test-HybridMailFlow.ps1
```

## Exit Criteria

- Required services are running.
- Server component state is expected.
- Databases are mounted and copies healthy.
- Transport queues are normal.
- No unexpected certificate, connector, or namespace issues are present.
- Evidence is attached to the change record.

## Communications

Send a closeout message containing:

- Change number
- Start and end time
- Summary of work completed
- Validation results
- Known issues or deferred actions
- Location of reports
