# Exchange Health Check Runbook

## Purpose

Run this procedure to collect a repeatable health snapshot of Exchange servers before maintenance, after patching, during incidents, or before migration waves.

## Scope

Included:

- Exchange service health
- Server component state
- Mailbox database copy status
- Optional queue depth
- CSV, HTML, JSONL, and transcript evidence

Not included:

- Backup restore testing
- Mail gateway deep diagnostics
- Microsoft 365 service health
- End-user client troubleshooting

## Prerequisites

- Exchange Management Shell or approved remote Exchange session
- Exchange RBAC permissions for health and inventory cmdlets
- Write access to the local output folder
- Change or incident ticket number, if required by policy

## Procedure

1. Open an approved administrative PowerShell session.
2. Confirm AD replication health if the check precedes a change.

   ```powershell
   .\scripts\identity\Test-ADReplicationHealth.ps1
   ```

3. Run the Exchange health check.

   ```powershell
   .\scripts\health\Invoke-ExchangeHealthCheck.ps1 -IncludeQueues -EnableTranscript
   ```

4. Review the generated HTML report.
5. Investigate any `Unhealthy` or `Warning` results.
6. Attach the CSV and HTML output to the change or incident record.

## Escalation Criteria

Escalate before proceeding with a maintenance or migration window when:

- Required Exchange services are stopped unexpectedly.
- DAG copy queues or replay queues are above threshold.
- Transport queues are growing or stuck in retry.
- Certificates are expired or near expiry.
- AD replication failures are present.

## Expected Evidence

- `exchange-health-check.csv`
- `exchange-health-check.html`
- JSONL log file
- Optional transcript file

## Rollback Triggers

This runbook is read-only. Rollback applies to the larger change window. Stop the planned change if health checks show unresolved critical issues.
