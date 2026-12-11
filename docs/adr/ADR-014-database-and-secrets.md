# ADR-014 — Managed PostgreSQL and runtime credentials

**Status** Accepted for offline implementation, 2026-12-10.

**Context** The platform relies on private PostgreSQL and should avoid storing passwords in IaC.

**Decision** Use private encrypted RDS PostgreSQL with TLS required. DEV runs Single-AZ with a one-day backup window. PROD models Multi-AZ, 14-day recovery and deletion protection. Use RDS-generated Secrets Manager credentials without reading the payload from Terraform. In disposable DEV only, root on the host may run a verified-TLS read-only diagnostic using the current secret.

**Alternatives** Manually seeding an app user introduces a second lifecycle and an operator setup step. A scoped DB role or IAM DB auth is appropriate for persistent environments. Self-managed PostgreSQL shifts patching and backups onto the operator.

**Trade-offs** The DEV master identity can still change data even though the diagnostic runs a fixed read-only transaction. Trusted host operators can obtain it. Service-managed rotation applies under RDS defaults and is pending live verification. If the managed secret integration is unavailable, the full deployment is blocked. DEV omits the final snapshot to limit residual charges.
