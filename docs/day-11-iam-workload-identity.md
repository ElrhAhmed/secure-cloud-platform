# Day 11 — IAM and private S3 workload identity

Lab evidence from 2026-11-29 session; documented 2026-12-08. IAM/S3 workload test validated; secrets implementation deferred to Terraform.

## Requirement and design
EC2 reads private S3 objects without permanent access keys. EC2 trust policy, role `ec2reads3`, read policy `Getobjects3`, instance profile, HTTPS egress and S3 Gateway Endpoint. Read-only policy intended to scope GetObject to dedicated test bucket.

## Evidence
Simulator showed one allowed and three denied actions; subsequent screenshot showed four denied actions, exact unrelated ARN collapsed. Actual terminal output confirmed:
- Download of atlas.txt succeeded.
- Local file content: `testing aws s3`.
- ListObjectsV2 failed with AccessDenied; assumed-role/ec2reads3/<INSTANCE-ID> lacked s3:ListBucket.
Account, bucket and instance identifiers omitted. No live upload/delete test claimed.

## Architecture finding
Test source IP was in data subnet CIDR, not intended application tier. Main route table included S3 endpoint route; shared route associations require correction in Terraform. Separate app/data route tables and scope endpoint access to app tier.

## Cost and remaining work
EC2 was running during the test; stop was instructed but not confirmed. Inventory and billing check before new deployments. Secrets storage/retrieval and rotation not yet tested.
