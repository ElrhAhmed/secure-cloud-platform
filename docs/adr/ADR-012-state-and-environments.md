# ADR-012 — State isolation and lifecycle

**Status** Accepted for offline implementation, 2026-12-10.

**Context** State can expose infrastructure metadata and needs coordination, recoverability and separation.

**Decision** Retain isolated local bootstrap state and a single encrypted versioned S3 backend. Assign distinct keys to DEV, STAGING and PROD, with native S3 lockfiles. Instantiate the module graph in each root and reserve STAGING and PROD for offline review. Include an account allow-list for AWS provider and backend configuration.

**Alternatives** Local workload state simplifies initialization and weakens shared recovery. DynamoDB adds a second service and is deprecated for this backend. Separate AWS accounts give stronger administrative separation and are outside lab scope.

**Trade-offs** A shared bucket leaves a common administrative trust boundary. Per-key policy design gives a path to separation. Object versions improve recovery and incur ongoing storage costs. Preserve bootstrap state separately and retire the bucket only after verified workload destruction and authorized encrypted backups.
