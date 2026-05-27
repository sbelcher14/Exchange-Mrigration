# Post-Migration Validation

Post-migration validation confirms that user experience, routing, and operational state are stable after a mailbox wave or Exchange infrastructure change.

## User Experience Checks

- Outlook opens the migrated mailbox without repeated credential prompts.
- OWA loads successfully.
- Mobile access works or expected re-enrollment steps are communicated.
- Calendar free/busy works across on-premises and cloud mailboxes.
- Delegates can access mailboxes and calendars.
- Shared mailbox access works for migrated and non-migrated users.

## Mail Flow Checks

- Internal on-premises to on-premises delivery.
- On-premises to Exchange Online delivery.
- Exchange Online to on-premises delivery.
- External inbound delivery.
- External outbound delivery.
- Application relay delivery for approved systems.

## Operational Checks

```powershell
.\scripts\health\Invoke-ExchangeHealthCheck.ps1 -IncludeQueues
.\scripts\monitoring\Get-ExchangeQueueHealth.ps1
.\scripts\migration\Get-MailboxMigrationReport.ps1 -BatchName <BatchName>
.\scripts\hybrid\Test-HybridMailFlow.ps1
```

## Evidence to Capture

- Migration report CSV and HTML output.
- Queue health report.
- Any failed move request details.
- User acceptance confirmation for pilot or VIP mailboxes.
- Change bridge notes with timestamps.

## Common Findings

| Finding | Likely Area | Response |
| --- | --- | --- |
| Outlook credential loop | Autodiscover, identity, client cache | Check Autodiscover response and sign-in logs |
| Delayed external mail | Mail gateway, connector, DNS | Review transport queues and gateway logs |
| Free/busy failure | Organization relationship, OAuth | Validate hybrid configuration and federation/OAuth state |
| Delegate access issue | Permissions, migration timing | Re-check mailbox permissions and client refresh |
| Mobile sync issue | Device partnership, policy | Validate device access state and user guidance |

## Closeout

The migration wave should not be closed until critical issues are resolved, deferred risks are accepted, and evidence is attached to the change record.
