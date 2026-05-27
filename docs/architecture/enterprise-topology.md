# Enterprise Topology Diagram

The following text diagram describes the sample enterprise topology represented by this repository.

```text
                         +-----------------------+
                         | Microsoft 365 Tenant  |
                         | Exchange Online       |
                         | Entra ID              |
                         +-----------+-----------+
                                     ^
                                     |
                         Azure AD Connect Sync
                                     |
+-------------------+      +---------+----------+      +-------------------+
| Domain Controller |<---->| Active Directory   |<---->| Domain Controller |
| DC01              |      | Forest / Domain    |      | DC02              |
+-------------------+      +---------+----------+      +-------------------+
                                     ^
                                     |
                         Exchange recipient lookup
                                     |
               +---------------------+---------------------+
               |                                           |
      +--------+---------+                       +---------+--------+
      | Exchange EXCH01  |<---- DAG Replication ->| Exchange EXCH02 |
      | Active DB Copies |                       | Passive Copies   |
      +--------+---------+                       +---------+--------+
               |                                           |
               +---------------------+---------------------+
                                     |
                            SMTP connectors
                                     |
                         +-----------+-----------+
                         | Mail Gateway / EOP    |
                         +-----------+-----------+
                                     |
                                  Internet
```

## Operational Zones

| Zone | Examples | Automation Considerations |
| --- | --- | --- |
| Admin | Admin workstation, automation host | MFA, privileged access, transcript logging |
| Messaging | Exchange DAG, transport queues, certificates | Exchange RBAC, maintenance mode, service health |
| Identity | DCs, AD sites, Azure AD Connect | Replication health before recipient or hybrid changes |
| Cloud | Exchange Online, EOP, Entra ID | Separate cloud session, least privilege, no stored secrets |
| Perimeter | Mail hygiene, SMTP relay | Connector review, TLS validation, relay scope control |

## Scaling Notes

For a 500 to 3000 user environment, the toolkit assumes:

- A small Exchange DAG with two or more mailbox servers
- Multiple mailbox databases to support operational maintenance
- A limited number of documented relay connectors
- A staged mailbox migration model with batch reporting
- Daily or scheduled reporting through a controlled automation host

The exact server count, database count, storage layout, and namespace design should be sized through real requirements, not copied directly from this sample.
