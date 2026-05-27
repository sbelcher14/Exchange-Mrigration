# Credential and Secret Handling

This toolkit is designed to avoid credential storage. Scripts assume the operator has already established an approved administrative session.

## Rules Used by This Project

- Do not hard-code usernames, passwords, app secrets, certificate passwords, or tenant IDs.
- Do not commit `.pfx`, `.pem`, `.key`, `.cred`, `.secret`, `.env`, or local secret files.
- Use Exchange RBAC and just-in-time privileged access where available.
- Prefer managed identity for future Azure Automation or Graph integrations.
- Keep report output outside source control because reports can contain server names, mailbox addresses, and certificate metadata.

## Approved Session Examples

On-premises Exchange Management Shell:

```powershell
Add-PSSnapin Microsoft.Exchange.Management.PowerShell.SnapIn
```

Remote Exchange session pattern:

```powershell
$Session = New-PSSession -ConfigurationName Microsoft.Exchange `
    -ConnectionUri http://EXCH01/PowerShell/ `
    -Authentication Kerberos
Import-PSSession $Session -DisableNameChecking
```

Exchange Online connection should be established through the approved Exchange Online PowerShell module and organizational authentication policy.

## Report Handling

Treat generated reports as operational data:

- Store reports in secured operational locations.
- Remove or mask user names before public sharing.
- Do not publish certificate thumbprints from production environments.
- Do not publish internal server names, IP ranges, routing domains, or relay sources from production.

## Public Portfolio Guidance

Use a lab tenant or synthetic data for screenshots. If you need public examples, use the sample CSV files in `examples/output` or generate reports from a local lab.
