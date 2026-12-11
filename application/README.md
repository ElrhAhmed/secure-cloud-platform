# AtlasDesk demonstration application

The Python standard-library server exposes `GET /` and `GET /healthz` on TCP 8080. The root returns a logical node label such as `app_a`. Health reports web-process readiness independently of S3 and RDS. Public responses contain no AWS identifiers, diagnostics or customer data.

Cloud-init installs the app and units from compressed Terraform user data. The HTTP service runs as an unprivileged user with read-only application files and systemd restrictions, including denial of IMDS access. The separate tooling unit installs the PostgreSQL client and AWS CLI from the AL2023 repository. Application and bootstrap logs stay in the local journal and cloud-init logs.

From a permitted SSM session, run `sudo /opt/atlasdesk/diagnose.py s3`, `s3-deny`, or `database` as described in the [acceptance guide](../docs/ACCEPTANCE_TESTS.md). The database check is enabled in disposable DEV only. It retrieves the current RDS-managed secret with the instance profile, verifies PostgreSQL server identity against the AWS CA, then issues a fixed read-only TLS query. The password is held in memory and passed in the child process environment. Keep host administrator access tightly controlled. Diagnostics report coarse results, use bounded retries and never print secret or raw command output.
