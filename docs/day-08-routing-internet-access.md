# Day 8 — Routing and Internet-access verification

**Date:** 2026-11-21  
**Pillar:** BUILD  
**CDC:** Accelerated Day 8  
**Architecture location:** AWS / DEV VPC / public Internet edge  
**Region:** eu-west-3 (Paris)  
**Status:** Routing and outbound connectivity verified; cleanup reported complete by learner.

## Requirement

Prove that a temporary workload in the DEV public subnet can establish outbound Internet connectivity without giving private application/data subnets direct Internet Gateway routes.

## Design and implementation

Previously established DEV VPC: `10.10.0.0/16`, with public, app, and data subnets in two AZs. An Internet Gateway is attached to the VPC; the public route table contains `0.0.0.0/0 → IGW` and is associated with two public subnets. App and data subnets use local-only routing without a direct Internet Gateway route. NAT Gateway deployment remains deferred.

For verification, learner launched temporary Amazon Linux EC2 `dev-routing-test-02` in the public layer. Screenshot showed **Running**, **3/3 status checks passed**, an assigned public IPv4 address and browser EC2 Instance Connect configured with `ec2-user`. The screenshot itself did not establish the exact subnet name or the rule contents; route-table associations were later confirmed by the learner.

## Expected behavior

- EC2 routes off-subnet traffic to its Linux default gateway and AWS VPC routing forwards Internet-bound traffic through the IGW.
- Egress HTTPS and stateful return traffic are permitted by security controls.
- Private app/data subnet route tables have no direct default route to the IGW.

## Observed tests and evidence

**Observed command (user-supplied terminal output):**

```console
$ curl -I --connect-timeout 10 https://aws.amazon.com
HTTP/2 200
```

Result: **PASS** — external HTTPS endpoint returned HTTP 200 on 2026-11-21. This supports working DNS, TCP/TLS, egress and response path, but does not alone establish which AWS route-table entry was used.

**Observed command (user-supplied terminal output):**

```console
$ ip route
default via 10.10.1.1 dev ens5 proto dhcp src 10.10.1.251 metric 512
10.10.0.2 via 10.10.1.1 dev ens5 proto dhcp src 10.10.1.251 metric 512
10.10.1.0/24 dev ens5 proto kernel scope link src 10.10.1.251 metric 512
10.10.1.1 dev ens5 proto dhcp scope link src 10.10.1.251 metric 512
```

Result: **PASS** — Linux default gateway is the subnet router `10.10.1.1`. The EC2 OS routing table is distinct from the AWS VPC route table.

**Route-table inspection:** Screenshot showed the named public route table with 2 explicit subnet associations. Subsequently the learner confirmed the public default IGW route and private local-only routing were correct. This confirmation is **user-reported**, not independently obtained through AWS API access.

## Security review

- Security Groups control permission; routing determines packet path.
- During the exercise, broad SSH exposure was rejected in favor of the regional EC2 Instance Connect source.
- Removing temporary inbound SSH after testing reduces the attack surface.
- No NAT Gateway, ALB or RDS was required.

## Cost and cleanup

Learner reported on 2026-11-21 that the temporary SSH rule was removed, the disposable EC2 terminated and leftover temporary EBS/Elastic IP resources checked. **This is user-reported cleanup**, not independently corroborated via AWS API or billing review. Check AWS resources and costs again before any additional billable lab.

Persistent DEV VPC, six subnets, Internet Gateway and route tables are retained for Day 9.

## Acceptance and next step

Day 8 learning and outbound Internet connectivity demonstrated, with route-table verification and cleanup confirmed by learner. Continue to accelerated **Day 9 — Security Groups + one compute workload**. Future evidence could include sanitized AWS screenshots or CLI output for teardown and final route-table associations.

## Mastery notes

- Public IPv4 is insufficient without a valid route and permission controls.
- `0.0.0.0/0` is selected for destinations outside more-specific local routes.
- Linux uses `10.10.1.1` as its default gateway; AWS VPC route tables then determine the external next hop.
- Return traffic for an SG-authorized outgoing connection is allowed because SGs are stateful; NACLs are stateless.
