# Exchange Hybrid Coexistence Workflow

This workflow describes a controlled Exchange hybrid coexistence project. It is intentionally generic and should be adapted to the actual environment, risk profile, and Microsoft support guidance.

## Phase 1: Discovery

- Inventory Exchange servers, versions, certificates, connectors, namespaces, databases, and mailbox sizes.
- Validate AD replication and DNS health.
- Confirm accepted domains, remote domains, email address policies, and hybrid routing domains.
- Identify application relay dependencies and SMTP source IPs.
- Document public DNS, mail gateway, load balancer, and certificate ownership.

Relevant scripts:

```powershell
.\scripts\inventory\Get-SendConnectorInventory.ps1
.\scripts\inventory\Get-ExchangeCertificateInventory.ps1
.\scripts\reporting\Get-MailboxSizeReport.ps1
.\scripts\identity\Test-ADReplicationHealth.ps1
```

## Phase 2: Readiness

- Confirm Exchange servers are patched to the approved baseline.
- Validate certificates are not near expiry.
- Confirm hybrid connectors require TLS where appropriate.
- Confirm service health and DAG health before migration.
- Prepare pilot mailboxes and test accounts.

Relevant scripts:

```powershell
.\scripts\compliance\Get-ExchangePatchCompliance.ps1
.\scripts\health\Invoke-ExchangeHealthCheck.ps1 -IncludeQueues
.\scripts\health\Get-DagReplicationReport.ps1
.\scripts\hybrid\Test-HybridMailFlow.ps1
```

## Phase 3: Pilot Migration

- Move a small set of low-risk pilot mailboxes.
- Validate Outlook profile behavior, mobile devices, shared mailbox access, delegation, free/busy, and mail flow.
- Review move reports for large items, bad items, and throttling behavior.
- Update user communications and support desk scripts based on findings.

Relevant script:

```powershell
.\scripts\migration\Get-MailboxMigrationReport.ps1 -BatchName Pilot
```

## Phase 4: Wave Migration

- Group mailboxes by department, size, VIP status, dependencies, and support coverage.
- Avoid migrating application mailboxes and high-risk shared mailboxes without owner validation.
- Monitor queues, migration progress, and service health during each wave.
- Keep rollback or suspend/resume criteria visible to the migration bridge.

## Phase 5: Stabilization

- Confirm no unexpected on-premises mailboxes remain in migration scope.
- Review stale mailboxes, disconnected mailboxes, and unused shared mailboxes.
- Confirm inbound and outbound mail flow ownership.
- Update operational documentation and monitoring ownership.

Relevant scripts:

```powershell
.\scripts\reporting\Find-StaleMailboxes.ps1 -InactiveDays 120 -IncludeSharedMailboxes
.\scripts\monitoring\Get-ExchangeQueueHealth.ps1
.\scripts\hybrid\Test-HybridMailFlow.ps1
```

## Phase 6: Decommission Planning

Do not remove Exchange servers just because mailboxes have moved. Validate remaining dependencies first:

- Recipient management requirements
- SMTP relay dependencies
- Hybrid mail flow requirements
- Public folders or arbitration mailboxes
- Third-party integrations
- Compliance and journaling dependencies
- Supported management model for hybrid recipient attributes

Decommissioning should follow current Microsoft guidance and the organization's change control process.
