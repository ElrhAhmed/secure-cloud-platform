# Terraform roots and state

Bootstrap owns a versioned S3 bucket with SSE-S3, ACLs disabled, all public access controls, TLS enforcement, `force_destroy = false` and `prevent_destroy`. Its state starts and remains local. Encrypt a private backup outside Git and verify recovery access before using the bucket.

Each workload root uses the same platform composition and AWS lock version with a distinct key. Use the default workspace and the corresponding root. S3 native locking manages a sibling `.tflock` object during state operations.

| Root | State key | Lifecycle |
|---|---|---|
| `bootstrap` | Local `terraform.tfstate` | Retain until all workloads and recovery copies have been verified |
| `environments/dev` | `dev/terraform.tfstate` | Temporary, operator only |
| `environments/staging` | `staging/terraform.tfstate` | Offline design |
| `environments/prod` | `prod/terraform.tfstate` | Offline design |

Create a private `backend.s3.tfbackend` from the template in the target root. Set the verified bucket and account allow-list. The key, region, encryption and locking are defined in the root. Supply provider authentication from the existing operator profile. See [deployment](../docs/DEPLOYMENT.md).

## Least-privilege backend role design

Instantiate this access design separately for each environment in a managed deployment-role policy. Those dedicated roles are outside the implemented lab. The existing operator identity owns live execution. A designer can use the following policy fragment with the actual bucket and one environment key substituted.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:ListBucket",
      "Resource": "arn:aws:s3:::STATE_BUCKET",
      "Condition": {"StringLike": {"s3:prefix": ["ENV/terraform.tfstate", "env:/", "env:/*"]}}
    },
    {
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject"],
      "Resource": "arn:aws:s3:::STATE_BUCKET/ENV/terraform.tfstate"
    },
    {
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"],
      "Resource": "arn:aws:s3:::STATE_BUCKET/ENV/terraform.tfstate.tflock"
    }
  ]
}
```

The `env:/` prefix covers Terraform backend workspace discovery. Configure default workspace only and test the exact ListBucket request patterns with the selected Terraform version and intended role. Object read/write scopes remain limited to the environment. Give `s3:ListBucketVersions`, `s3:GetObjectVersion` and restoration authority to an approved recovery identity. See [HashiCorp S3 backend permissions](https://developer.hashicorp.com/terraform/language/backend/s3).

Recovery and retirement procedures are in the [recovery runbook](../docs/runbooks/README.md) and [teardown guide](../docs/TEARDOWN.md). To validate offline, run `scripts/terraform-offline.sh bootstrap` from the repository root and repeat for each environment.
