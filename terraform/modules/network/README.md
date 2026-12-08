# network module

**Status:** planned; no Terraform resources implemented.

## Responsibility
VPC, six subnets, explicit public/app/data route tables, IGW, S3 gateway endpoint; optional cost-reviewed egress.

## Implementation checklist
- [ ] Define inputs, outputs and dependencies.
- [ ] Implement main.tf, variables.tf, outputs.tf and versions.tf as appropriate.
- [ ] Format, validate, scan and review plan.
- [ ] Test expected behavior and security boundaries; record evidence and cleanup.
