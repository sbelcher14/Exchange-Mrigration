# Project Notes

I built this as the kind of toolkit I would want in front of me before touching a hybrid Exchange environment: enough automation to remove repetitive work, but still conservative enough that an admin has to review anything risky.

The goal is not to pretend this is a full enterprise monitoring platform. It is a practical operations repo that shows how I think about Exchange administration, migration evidence, and repeatable PowerShell.

## Why I Structured It This Way

- `src/ExchangeToolkit` keeps the boring shared pieces in one place: run folders, logs, CSV export, and HTML reports.
- `scripts` stays task-based because Exchange admins usually think in tasks during an incident or change window.
- `docs/runbooks` captures the operational side, because a good script without a procedure still leaves too much room for guesswork.
- `examples/output` uses fake data so the repo can be public without leaking anything from a real environment.

## Decisions I Made

- I used Windows PowerShell 5.1 compatibility because many Exchange 2016/2019 environments still run their admin tooling there.
- I kept write/change actions out of the main scripts. The receive connector script generates a review template, but it does not silently change production.
- I chose CSV and HTML because they are easy to attach to a ticket, hand to a manager, or import into Excel/Power BI.
- I used JSONL logs because they are easy to ship later to Log Analytics, Splunk, or another SIEM.

## Known Limits

- The scripts need to run from an Exchange-aware admin session; they do not create privileged sessions for you.
- The repo does not include real screenshots because those should come from a lab, not a production tenant.
- Pester tests are only started. The next useful step would be mocks for Exchange cmdlets.
- The patch compliance script still needs an environment-specific approved CU/SU baseline.

## What I Would Build Next

- Mocked Pester tests for each report script.
- Teams or email alerting for failed daily snapshots.
- A Power BI dashboard using the CSV output.
- Azure Automation hybrid worker examples.
- Optional Graph enrichment for user and licensing context.
