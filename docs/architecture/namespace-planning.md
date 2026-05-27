# Namespace Planning Examples

Namespace planning is a core part of Exchange hybrid stability. The examples below are generic and should be replaced with the organization's approved domain names in a real design.

## Common Namespace Model

| Namespace | Purpose | Example |
| --- | --- | --- |
| Client access | Outlook, EWS, Autodiscover target | `mail.example.com` |
| Autodiscover | Client profile discovery | `autodiscover.example.com` |
| SMTP accepted domain | Primary email domain | `example.com` |
| Hybrid routing domain | Exchange Online coexistence routing | `example.mail.onmicrosoft.com` |
| Admin endpoint | Administrative access, if used | `admin-mail.example.com` |

## Certificate Subject Alternative Names

Typical SAN planning for a hybrid Exchange certificate:

```text
mail.example.com
autodiscover.example.com
legacy.example.com
smtp.example.com
```

Only include names that are actually required. Avoid carrying old namespaces indefinitely unless a migration or coexistence requirement still exists.

## DNS Planning

| Record | Target | Notes |
| --- | --- | --- |
| `mail.example.com` | Load balancer or Exchange endpoint | Used by Outlook, EWS, OWA, ECP |
| `autodiscover.example.com` | Load balancer or Exchange endpoint | Critical during coexistence |
| MX | Mail gateway or EOP | Depends on mail flow design |
| SPF | Approved outbound senders | Include EOP, mail gateway, and third-party systems as approved |

## Coexistence Considerations

- Keep Autodiscover predictable during migration waves.
- Confirm OAuth and organization relationship configuration when using free/busy coexistence.
- Document which system owns inbound mail flow and outbound mail flow during every phase.
- Avoid changing public DNS and connector scope in the same window unless rollback is simple.
- Validate certificate bindings before moving namespaces to new Exchange servers.

## Operational Checklist

- Confirm certificate covers active namespaces.
- Confirm IIS and SMTP services are bound to the intended certificate.
- Confirm accepted domains and remote domains are documented.
- Confirm SPF, DKIM, and DMARC impact before changing outbound routing.
- Confirm mail hygiene connectors allow the intended Exchange source IPs.
