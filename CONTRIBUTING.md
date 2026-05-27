# Contributing

This project is written as a portfolio-ready infrastructure automation toolkit. Contributions should keep the tone and implementation realistic for Exchange 2016/2019 hybrid operations.

## Standards

- Use approved administrative sessions instead of embedded credentials.
- Include comment-based help for every script.
- Export operational evidence to `output/<operation>-<timestamp>/`.
- Prefer read-only inventory or validation scripts unless a change script is clearly documented and supports `-WhatIf`.
- Use parameter validation for environment-specific values.
- Avoid tenant names, real domains, employee names, mailbox addresses, IP ranges, or customer data in examples.

## Commit Style

Use concise operational commit messages:

- `docs: add hybrid coexistence workflow`
- `feat: add DAG replication reporting`
- `fix: handle empty queue report export`
- `chore: update analyzer settings`

## Pull Request Checklist

- Script has comment-based help.
- Script uses the shared logging/reporting module.
- Script does not store credentials or secrets.
- Example output is synthetic and clearly generic.
- Documentation was updated when behavior changed.
