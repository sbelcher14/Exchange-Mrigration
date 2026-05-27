# GitHub Presentation

## Repository Naming

Recommended:

```text
exchange-powershell-automation-toolkit
```

Alternatives:

```text
hybrid-exchange-automation-toolkit
enterprise-exchange-admin-toolkit
m365-exchange-ops-automation
```

Use lowercase, hyphen-separated names. Avoid buzzwords that overstate the project.

## Short Description

Use a concise project description:

```text
Production-style PowerShell toolkit for Exchange 2016/2019 hybrid administration, migration reporting, and operational health checks.
```

## Pinned Repo Strategy

Pin this repository with:

- A cloud infrastructure repository, such as Terraform or Azure landing zone work
- A monitoring or dashboard repository
- A scripting or automation repository with tests

Together, those projects tell a story: infrastructure operations, cloud growth, automation quality, and reporting maturity.

## Commit Naming Standards

Recommended commit format:

```text
feat: add Exchange queue health report
docs: add maintenance window runbook
fix: handle empty certificate inventory results
chore: add PSScriptAnalyzer workflow
```

Keep commits scoped. A recruiter may never inspect commit history, but hiring managers often appreciate a clean engineering trail.

## README Presentation

The README should make the value obvious in the first screen:

- What the toolkit does
- Which technologies it demonstrates
- Why it is realistic
- How to run one or two key scripts
- Where example outputs live

## Screenshot Strategy

Use lab-generated screenshots only. Good screenshots:

- HTML health report
- Mailbox migration summary
- Queue health report
- Folder structure in VS Code
- Power BI concept dashboard from synthetic data

Do not show production tenant names, IP addresses, server names, certificate thumbprints, or user information.
