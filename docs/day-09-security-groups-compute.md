# Day 9 — Security Groups and compute

Lab date: 2026-11-21. Retrospective documentation: 2026-11-29.
Status: practiced; acceptance evidence incomplete.

## Requirement and design
Restrict workload communication to required flows. Security groups are stateful workload-level filters; routes provide reachability, while NACLs are stateless subnet-level filters. The intended database ingress source is the application security group, not the entire VPC CIDR.

## Learning and reported results
The learner correctly explained that the local route 10.10.0.0/16 enables intra-VPC routing, that response traffic for an allowed connection is permitted by stateful security groups, and that a workload outside the approved source security group is not authorized by that database ingress rule alone. The learner rejected broad VPC-wide database ingress. Two EC2 instances were reported stopped after the lab.

## Verification gaps
No exact SG rule export, application port, terminal output, or independently verified allowed/denied network test is available in the retained conversation. Confirm actual rules and test results before closing the milestone. NACL comparison was covered conceptually in prior networking lessons.

## Cost and cleanup
Stopped instances may retain billable EBS volumes and other resources. Confirm current EC2, EBS, public IPv4 and billing inventory; terminate disposable instances only after confirming they are no longer needed and preserving legitimate evidence.
