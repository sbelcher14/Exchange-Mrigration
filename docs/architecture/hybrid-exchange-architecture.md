# Hybrid Exchange Architecture

This project models a practical Exchange 2016/2019 hybrid administration environment for a 500 to 3000 user enterprise. The intent is to show operational understanding, not to claim a universal target architecture.

## Logical Components

| Component | Role |
| --- | --- |
| Exchange 2016/2019 Mailbox servers | Mailbox databases, transport services, client access services, hybrid mail flow |
| Database Availability Group | Database copy resiliency and maintenance flexibility |
| Active Directory Domain Services | Recipient objects, RBAC, SCP, service discovery, authentication dependencies |
| Azure AD Connect | Hybrid identity synchronization into Microsoft 365 |
| Exchange Online | Cloud mailboxes, migration target, hybrid coexistence endpoint |
| Edge or perimeter mail hygiene | Optional inbound and outbound SMTP filtering |
| Automation host | Runs approved PowerShell sessions, scheduled checks, and report exports |

## Reference Topology

```text
Internet
  |
  v
Mail Hygiene / Secure Mail Gateway
  |
  +-----------------------------+
  |                             |
  v                             v
Exchange Hybrid Namespace       Exchange Online Protection
mail.example.com                tenant.mail.protection.outlook.com
  |                             |
  v                             v
Exchange 2016/2019 DAG <-----> Exchange Online
  |
  +-- EXCH01 active DB copies
  +-- EXCH02 passive DB copies
  |
  v
Active Directory Domain Services
  |
  v
Azure AD Connect -> Microsoft Entra ID
```

## Operating Assumptions

- Exchange servers are domain joined and managed through Exchange Management Shell.
- Administrative access uses RBAC and approved privileged accounts.
- Hybrid configuration is managed through formal change control.
- Mailbox migration waves are planned, tracked, and validated.
- Connectors, certificates, and namespaces are documented before changes.
- Monitoring and reports are stored outside source control.

## What the Toolkit Validates

- Exchange service health and component state
- Mailbox database mount state, size, and backup age
- DAG database copy and content index health
- Transport queue pressure
- Certificate expiry and service binding
- Send and receive connector posture
- Active Directory replication health
- Mailbox migration wave status
- Hybrid mail flow configuration indicators

## What the Toolkit Does Not Replace

- Microsoft Exchange Health Checker
- Formal backup validation
- Security review of relay connectors
- Mail hygiene platform monitoring
- Microsoft 365 service health monitoring
- Change advisory board approval
- Disaster recovery testing

Use this toolkit as an operational reporting and documentation pattern, not as the only source of truth.
