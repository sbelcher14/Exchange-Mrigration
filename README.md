# Exchange + PowerShell Automation Toolkit

A practical PowerShell toolkit for Exchange 2016/2019 hybrid administration, migration readiness, health reporting, and operations documentation.

I built this as a portfolio-friendly version of the kind of toolkit I would want during daily Exchange operations or before a maintenance window. The scripts are intentionally conservative: most of them collect evidence, generate reports, or build review templates instead of making production changes automatically.

The examples use fake data and generic names so the repository can be public without exposing a real company, tenant, server, mailbox, certificate, or network.

## Why I Built This

Hybrid Exchange administration sits in the middle of a lot of infrastructure work: Active Directory, DNS, certificates, SMTP routing, Exchange Online, identity sync, and change control. I wanted this repo to show that work in a realistic way, not just as a collection of one-off scripts.

The project demonstrates:

- Exchange 2016/2019 operations and hybrid coexistence awareness
- PowerShell automation with reusable helpers, parameter validation, and comment-based help
- Structured logging, transcript support, CSV exports, and HTML reporting
- Active Directory replication and hybrid identity dependency checks
- Migration planning, rollback procedures, and maintenance window discipline
- Security-conscious scripting with no embedded credentials or secrets
- GitHub-ready documentation, quality checks, and recruiter-friendly presentation

## Feature Overview

| Area | Capability |
| --- | --- |
| Health | Exchange server health, service health, database status, DAG replication, queue depth |
| Inventory | Send connectors, receive connectors, Exchange certificates, patch baseline reporting |
| Migration | Mailbox move reporting, receive connector migration export, coexistence workflow docs |
| Identity | AD replication validation for domain controllers supporting Exchange |
| Reporting | Centralized output folders, JSONL logs, optional transcripts, CSV and HTML reports |
| Security | No credential persistence, parameter validation, review-first migration templates |
| Documentation | Runbooks, maintenance procedures, rollback planning, namespace planning |

## Design Choices

- Read-only checks are the default because Exchange changes deserve review and change control.
- Output is timestamped so reports can be attached to tickets or compared across maintenance windows.
- CSV is included because admins still live in Excel during migrations.
- HTML reports are included because they are easier to hand to a manager or change bridge.
- JSONL logs are included because they can be shipped later to Log Analytics, Splunk, or another SIEM.
- The module stays small on purpose. I wanted enough reuse to avoid copy/paste logging code, but not a framework that hides what the scripts are doing.

## Technologies Used

- Windows PowerShell 5.1
- Exchange Management Shell for Exchange 2016/2019
- Exchange Online PowerShell for optional hybrid validation context
- Active Directory PowerShell module
- PowerShell remoting and WinRM
- CSV, JSONL, and HTML reporting
- GitHub Actions with PSScriptAnalyzer

## Architecture Overview

The toolkit assumes a common hybrid Exchange footprint for a 500 to 3000 user organization:

```text
Admin Workstation or Automation Host
  |
  | PowerShell remoting / Exchange Management Shell
  v
On-premises Exchange 2016/2019 DAG
  |-- EXCH01 / EXCH02 mailbox and transport services
  |-- Mailbox databases with active and passive copies
  |-- Send and receive connectors for internet, application relay, and hybrid mail flow
  |
  | Active Directory lookup, RBAC, SCP, and recipient management
  v
Active Directory Domain Services
  |
  | Azure AD Connect sync and hybrid identity
  v
Microsoft 365 / Exchange Online
```

See the architecture notes in [docs/architecture](docs/architecture) for topology, namespace planning, and coexistence workflow examples.

For a more personal explanation of the tradeoffs and next steps, see [PROJECT-NOTES.md](PROJECT-NOTES.md).

## Repository Structure

```text
.
|-- .github/workflows/              # PowerShell analyzer workflow
|-- config/                         # Toolkit thresholds and service baselines
|-- docs/
|   |-- architecture/               # Hybrid topology and namespace planning
|   |-- migration/                  # Checklists and validation procedures
|   |-- portfolio/                  # Resume and GitHub presentation guidance
|   |-- runbooks/                   # Operational runbooks and rollback plans
|   `-- security/                   # Credential and access handling notes
|-- examples/output/                # Synthetic report examples
|-- scripts/
|   |-- Invoke-DailyOpsSnapshot.ps1  # Daily/pre-change wrapper
|   |-- compliance/                 # Patch compliance reporting
|   |-- health/                     # Exchange, database, DAG checks
|   |-- hybrid/                     # Hybrid mail flow validation
|   |-- identity/                   # AD replication validation
|   |-- inventory/                  # Connector and certificate inventory
|   |-- migration/                  # Migration reporting and connector export
|   |-- monitoring/                 # Queue and service monitoring
|   `-- reporting/                  # Mailbox size and stale mailbox reports
|-- src/ExchangeToolkit/            # Shared logging and reporting module
|-- tests/                          # Placeholder for Pester expansion
|-- PSScriptAnalyzerSettings.psd1
|-- CONTRIBUTING.md
|-- LICENSE
|-- PROJECT-NOTES.md
`-- README.md
```

## Script Catalog

| Script | Purpose |
| --- | --- |
| `scripts/Invoke-DailyOpsSnapshot.ps1` | Runs the core daily/pre-change checks from one command and creates a manifest |
| `scripts/health/Invoke-ExchangeHealthCheck.ps1` | Server health summary across services, components, database copies, and queues |
| `scripts/health/Get-MailboxDatabaseStatus.ps1` | Database mount, size, backup, and optional mailbox count reporting |
| `scripts/health/Get-DagReplicationReport.ps1` | DAG copy status, replay queue, copy queue, and content index reporting |
| `scripts/inventory/Get-SendConnectorInventory.ps1` | Send connector routing, TLS, address space, and source server inventory |
| `scripts/migration/Export-ReceiveConnectorConfiguration.ps1` | Receive connector export and review-first migration template generation |
| `scripts/migration/Get-MailboxMigrationReport.ps1` | Move request status, progress, failures, and stalled migration review |
| `scripts/inventory/Get-ExchangeCertificateInventory.ps1` | Certificate service assignment, SAN, private key, and expiry reporting |
| `scripts/monitoring/Get-ExchangeQueueHealth.ps1` | Transport queue depth and retry risk reporting |
| `scripts/identity/Test-ADReplicationHealth.ps1` | AD replication partner health for Exchange dependencies |
| `scripts/reporting/Get-MailboxSizeReport.ps1` | Mailbox size, deleted item size, item count, and last logon reporting |
| `scripts/reporting/Find-StaleMailboxes.ps1` | Stale mailbox discovery for lifecycle and migration cleanup review |
| `scripts/hybrid/Test-HybridMailFlow.ps1` | Hybrid configuration and mail flow readiness validation |
| `scripts/compliance/Get-ExchangePatchCompliance.ps1` | Exchange build inventory and optional security update checks |
| `scripts/monitoring/Get-ExchangeServiceHealth.ps1` | Windows service health for Exchange servers |

## Setup

1. Clone the repository to an administrative workstation or automation host.

   ```powershell
   git clone https://github.com/<your-user>/exchange-powershell-automation-toolkit.git
   cd exchange-powershell-automation-toolkit
   ```

2. Run from an approved administrative PowerShell session.

   - For on-premises Exchange scripts, use Exchange Management Shell or a remote Exchange session.
   - For AD replication checks, install RSAT Active Directory PowerShell tools.
   - For hybrid validation, connect to the relevant Exchange Online session separately when cloud-side cmdlets are required.

3. Import the helper module if you want to test it directly.

   ```powershell
   Import-Module .\src\ExchangeToolkit\ExchangeToolkit.psd1 -Force
   Get-Command -Module ExchangeToolkit
   ```

4. Review `config/toolkit.settings.psd1` and adjust thresholds for your lab or demo environment.

## Usage Examples

Run the checks I would normally want before a change window:

```powershell
.\scripts\Invoke-DailyOpsSnapshot.ps1 -IncludeADReplication -ContinueOnError
```

Run a health check with queue depth and transcript logging:

```powershell
.\scripts\health\Invoke-ExchangeHealthCheck.ps1 -IncludeQueues -EnableTranscript
```

Inventory Exchange certificates and flag certificates expiring within 60 days:

```powershell
.\scripts\inventory\Get-ExchangeCertificateInventory.ps1 -WarningDays 60
```

Export receive connectors from a server replacement project and create a review template:

```powershell
.\scripts\migration\Export-ReceiveConnectorConfiguration.ps1 `
    -Server EXCH01 `
    -GenerateMigrationTemplate `
    -TargetServerPlaceholder EXCH03
```

Report mailbox migration progress for a migration wave:

```powershell
.\scripts\migration\Get-MailboxMigrationReport.ps1 -BatchName Wave-03
```

Validate AD replication before Exchange maintenance:

```powershell
.\scripts\identity\Test-ADReplicationHealth.ps1 -MaxDeltaMinutes 60
```

## Known Limits

- These scripts expect an Exchange-aware administrative session. They do not create privileged sessions or bypass RBAC.
- The toolkit is not a replacement for the Microsoft Exchange Health Checker, enterprise monitoring, or backup validation.
- Patch compliance still needs an environment-specific approved CU/SU baseline.
- Pester coverage is intentionally light right now; the next step would be mocked tests around Exchange cmdlet output.
- Screenshots should come from a lab or demo environment, not production.

## Logging and Reporting

Every script creates a timestamped run folder:

```text
output/
`-- ExchangeHealthCheck-20260526-090000/
    |-- csv/
    |   `-- exchange-health-check.csv
    |-- html/
    |   `-- exchange-health-check.html
    `-- logs/
        |-- ExchangeHealthCheck-20260526-090000.jsonl
        `-- ExchangeHealthCheck-20260526-090000.transcript.txt
```

Logging design:

- JSONL structured logs for ingestion into SIEM, Log Analytics, or future dashboards
- Optional PowerShell transcripts for command evidence
- CSV exports for Excel, Power BI, and ticket attachments
- HTML reports for maintenance summaries and operational review

## Screenshots

Screenshots are intentionally placeholders until the toolkit is run in a lab environment:

- `screenshots/exchange-health-html-report.png`
- `screenshots/dag-replication-html-report.png`
- `screenshots/mailbox-migration-wave-summary.png`
- `screenshots/power-bi-dashboard-concept.png`

## Example Outputs

Synthetic examples are included under [examples/output](examples/output):

- `exchange-health-check.sample.csv`
- `mailbox-migration-report.sample.csv`
- `queue-health.sample.csv`

These files use generic server and mailbox data and are safe for public portfolio use.

## Security Disclaimer

This toolkit is for lab, portfolio, and controlled administrative use. Validate every script in a non-production environment before using it against production Exchange systems.

Security principles used in this repository:

- No hard-coded credentials
- No tenant secrets, certificates, or private keys committed to source control
- Scripts assume existing RBAC and approved administrative sessions
- Migration templates are generated for review, not blind execution
- Output folders are ignored by Git to reduce accidental data exposure
- Connector, relay, and certificate changes require formal change control

## Roadmap and Advanced Enhancements

Things I would add next:

- Microsoft Graph integration for service health, mailbox insights, and Entra ID metadata
- Teams webhook alerting for health check failures
- Azure Automation runbooks with managed identity where supported
- Power BI dashboards from CSV or Log Analytics output
- Email alerting through approved SMTP relay or Graph send mail
- Scheduled task deployment templates
- REST API wrapper for exposing read-only report status
- Pester tests with mocked Exchange cmdlets
- JSON schema for standardized report contracts

## Resume Optimization

High-value areas for recruiters and ATS:

- `PowerShell`, `Exchange 2016`, `Exchange 2019`, `Hybrid Exchange`, `Microsoft 365`, `Active Directory`, `DAG`, `mailbox migration`, `PowerShell remoting`, `automation`, `monitoring`, `reporting`, `PSScriptAnalyzer`

High-value areas for hiring managers:

- The scripts show operational judgment: health checks, rollback planning, migration reporting, and secure connector migration.
- The docs show infrastructure ownership: maintenance windows, validation steps, and realistic hybrid dependencies.
- The repo shows engineering maturity: modular code, structured logs, CI, examples, and clear security boundaries.

See [docs/portfolio/resume-positioning.md](docs/portfolio/resume-positioning.md) for detailed resume and interview positioning.

## GitHub Presentation

Recommended repository name:

```text
exchange-powershell-automation-toolkit
```

Recommended short description:

```text
Production-style PowerShell toolkit for Exchange 2016/2019 hybrid administration, migration reporting, and operational health checks.
```

Recommended pinned repo strategy:

- Pin this repository beside one cloud infrastructure project and one monitoring/reporting project.
- Use a clean README screenshot after running the toolkit in a lab.
- Keep commits small and operationally named, such as `feat: add queue health reporting`.

See [docs/portfolio/github-presentation.md](docs/portfolio/github-presentation.md) for more presentation guidance.
