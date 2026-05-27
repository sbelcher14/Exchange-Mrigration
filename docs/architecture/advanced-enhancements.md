# Advanced Enhancement Ideas

These enhancements are intentionally not required for the base toolkit. They are strong follow-up projects for showing cloud engineering growth beyond traditional Exchange administration.

## Microsoft Graph Integration

- Pull Microsoft 365 service health and message center posts.
- Enrich mailbox reports with Entra ID account state, department, manager, and license assignment.
- Send approved notification mail through Graph instead of legacy SMTP relay.

## Teams Alerting

- Post health check failures to a Teams channel through an incoming webhook or workflow.
- Include report links, severity, affected server, and run ID.
- Keep Teams messages short and actionable.

## Azure Automation

- Run read-only checks from Azure Automation where connectivity and authentication are approved.
- Use managed identity for Graph-based cloud checks.
- Use hybrid runbook workers for on-premises Exchange and AD checks.

## Power BI Dashboards

- Import CSV or Log Analytics data.
- Track mailbox growth, queue incidents, migration completion, and certificate expiry.
- Publish sanitized dashboard screenshots for portfolio use.

## Email Alerting

- Send HTML summaries to an operations distribution list.
- Use an approved relay connector or Graph send mail.
- Include severity thresholds and avoid sending sensitive details to broad audiences.

## Scheduled Task Automation

- Provide an XML scheduled task template for daily health checks.
- Run under a managed service account where supported.
- Store output on a secured operations share outside the repository.

## REST API Wrapper

- Expose read-only run metadata for dashboard integration.
- Return last run status, report path, and summary counts.
- Do not expose raw mailbox, connector, or certificate data without authentication and authorization.
