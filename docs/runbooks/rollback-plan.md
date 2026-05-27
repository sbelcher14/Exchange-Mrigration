# Rollback Planning

Rollback planning should be specific to the change. The examples below describe the type of rollback thinking expected for Exchange hybrid operations.

## General Rollback Principles

- Define rollback before implementation starts.
- Record objective rollback triggers.
- Keep changes small enough to reverse in the approved window.
- Avoid combining mailbox migration, DNS, certificate, and connector changes in one window unless unavoidable.
- Preserve pre-change exports.

## Connector Change Rollback

Pre-change evidence:

```powershell
.\scripts\inventory\Get-SendConnectorInventory.ps1
.\scripts\migration\Export-ReceiveConnectorConfiguration.ps1 -Server EXCH01
```

Rollback approach:

- Restore previous connector settings from exported CSV and change notes.
- Revert source transport servers if routing changed.
- Revert remote IP ranges if relay scope changed.
- Confirm TLS settings and certificate names.
- Validate mail flow and queue health.

## Certificate Change Rollback

Pre-change evidence:

```powershell
.\scripts\inventory\Get-ExchangeCertificateInventory.ps1
```

Rollback approach:

- Confirm prior certificate is still present and has private key.
- Re-bind services to the prior certificate if required.
- Recycle only the services required by the approved procedure.
- Validate SMTP, IIS, and hybrid mail flow.

## Mailbox Migration Rollback

Rollback may mean suspending, resuming, or moving a mailbox back depending on migration state and business risk.

Decision factors:

- Is the move completed?
- Is the user actively impacted?
- Are Outlook, mobile, and delegate scenarios working?
- Is mail flow healthy?
- Is rollback lower risk than remediation?

Evidence:

```powershell
.\scripts\migration\Get-MailboxMigrationReport.ps1 -BatchName <BatchName>
.\scripts\hybrid\Test-HybridMailFlow.ps1
```

## Server Maintenance Rollback

Rollback approach:

- Stop implementation.
- Restore server component state using the organization's approved process.
- Confirm database activation state.
- Confirm required services are running.
- Confirm queues are normal.
- Re-open the service to users only after validation succeeds.

## Closeout

Document:

- What was rolled back
- Why rollback was triggered
- Evidence collected
- Current service state
- Follow-up owner and next action
