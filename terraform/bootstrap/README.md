# State backend bootstrap

The bootstrap is independent of the workloads and starts with local state. It creates one account-qualified bucket with versioning, SSE-S3, TLS enforcement, ownership controls and public-access blocking. Terraform prevents accidental deletion and will not purge the bucket automatically.

Use the [operator deployment guide](../../docs/DEPLOYMENT.md) for reviewed bootstrap execution and verification. Store encrypted local-state backups privately. [Terraform state design](../README.md) covers access and locking, and [teardown](../../docs/TEARDOWN.md) covers final backend retirement.
