# Day 7 — VPC and CIDR Design

**Project:** Enterprise Secure Cloud Platform + Cloud SOC  
**CDC position:** Week 2 / Day 7  
**Pillar:** BUILD  
**Architecture location:** AWS → DEV → network foundation  
**Region:** Europe (Paris) `eu-west-3`  
**Status:** Implemented and verified during the project session

---

## Objective

Design and manually create the DEV VPC and subnet layout before configuring Internet routing, NAT, Security Groups, or compute workloads.

The focus of Day 7 is to understand:

- VPC and subnet boundaries;
- CIDR notation;
- public vs private network intent;
- Availability Zones and failure domains;
- subnet sizing and non-overlapping address ranges;
- the difference between routing and security controls.

---

## 1. Network Architecture Decision

### VPC

```text
DEV VPC: 10.10.0.0/16
```

This provides a large private RFC1918 address space that can be divided into smaller subnets while leaving room for future growth.

### Subnet plan

```text
VPC: 10.10.0.0/16

AZ-A: eu-west-3a
Public-A  10.10.1.0/24
App-A     10.10.11.0/24
Data-A    10.10.21.0/24

AZ-B: eu-west-3b
Public-B  10.10.2.0/24
App-B     10.10.12.0/24
Data-B    10.10.22.0/24
```

The address blocks were intentionally grouped by layer:

```text
1.x / 2.x    → public layer
11.x / 12.x  → application layer
21.x / 22.x  → data layer
```

This improves readability and troubleshooting.

---

## 2. CIDR Understanding

### VPC CIDR

`10.10.0.0/16` means the first 16 IPv4 bits identify the network portion.

```text
32 total bits
-16 network bits
=16 remaining address bits
```

Total address count:

```text
2^16 = 65,536 addresses
```

### Subnet CIDR

Each `/24` subnet contains:

```text
2^8 = 256 total IPv4 addresses
```

AWS reserves five IPv4 addresses per subnet, leaving 251 usable addresses for customer resources.

For example, in `10.10.1.0/24`, AWS reserves:

```text
10.10.1.0   network address
10.10.1.1   VPC router
10.10.1.2   DNS-related use
10.10.1.3   reserved by AWS for future use
10.10.1.255 reserved broadcast address
```

The `.3` address is reserved by AWS for potential future platform/network functionality and cannot be assigned to customer resources.

---

## 3. Subnet as a Network, Not a Host

A subnet CIDR identifies an entire network segment.

Example:

```text
10.10.11.0/24 = subnet/network
10.10.11.37   = individual host/interface IP
```

An EC2 instance communicates through a network interface (ENI), and the IP address is assigned to that interface.

Conceptual hierarchy:

```text
VPC    = large virtual network
Subnet = smaller network segment inside the VPC
ENI    = network interface
IP     = address assigned to the ENI
EC2    = compute instance using the ENI
```

---

## 4. Availability Zone Design

The architecture uses two Availability Zones:

```text
eu-west-3a

eu-west-3b
```

A subnet belongs to exactly one Availability Zone.

The application layer is split across both AZs to support a high-availability target architecture. If one AZ fails, workloads in the other AZ can continue serving traffic when fronted by a healthy load-balancing design.

The data layer also spans both AZs so managed database services can use multiple network placement options for high availability.

Important distinction:

```text
2 data subnets ≠ automatically 2 database instances
```

The subnet layout simply makes multi-AZ database placement possible.

---

## 5. Public vs Private Subnet Concept

A subnet is not public or private because of its name.

### Public subnet

A subnet becomes public from a routing perspective when its route table contains a default route to an Internet Gateway, for example:

```text
0.0.0.0/0 -> Internet Gateway
```

A resource also needs appropriate public addressing and security rules for direct IPv4 Internet communication.

### Private subnet

A private subnet has no direct route to an Internet Gateway.

A private workload may later use NAT for controlled outbound Internet access without allowing unsolicited inbound Internet connections.

### Current Day 7 state

At the end of Day 7, the subnets named `public` are only public by architectural intent.

No Internet Gateway or Internet default route has been created yet, so the actual routing behavior is still private/local-only.

> Names describe intent. Routing defines behavior.

---

## 6. Routing vs Security

Routing and security controls solve different problems.

```text
Routing
= Where can the packet go?

Security Group / NACL
= Is the traffic allowed?
```

Example:

```text
App subnet -> DB subnet
Route exists: yes
DB Security Group allows TCP/5432: no
Result: connection fails
```

A valid route does not bypass Security Groups or NACLs.

---

## 7. Security Group vs NACL Concepts Reviewed

### Security Group

- workload/network-interface scope;
- stateful;
- allow rules;
- return traffic for established allowed connections is automatically recognized.

### NACL

- subnet scope;
- stateless;
- allow and deny rules;
- inbound and outbound paths must both be considered.

Security Groups will be the project's primary workload-level least-privilege mechanism. NACLs will be used only when there is a clear subnet-level requirement.

---

## 8. Gateway and Routing Concepts Reviewed

### Gateway

A gateway provides a path between networks or routing domains.

### Internet Gateway

An AWS Internet Gateway is an AWS-managed logical component attached to the VPC boundary that enables Internet routing when combined with the correct route table, addressing, and security configuration.

It is often drawn outside or on the edge of a VPC diagram because it represents the boundary between the VPC routing domain and the public Internet.

### Routing protocols reviewed

- BGP — inter-domain / Internet and cloud-edge connectivity
- OSPF — common enterprise internal routing protocol
- IS-IS — common provider/core link-state protocol
- RIP — older distance-vector protocol

Inside a normal AWS VPC, the project primarily uses AWS route tables rather than running these dynamic routing protocols directly.

---

## 9. Implemented Resources

### VPC

```text
CIDR: 10.10.0.0/16
Region: eu-west-3
DNS resolution: enabled
DNS hostnames: enabled
```

### Subnets

| Name | CIDR | Availability Zone | Intended Layer |
|---|---|---|---|
| `dev-public-a` | `10.10.1.0/24` | `eu-west-3a` | Public |
| `dev-public-b` | `10.10.2.0/24` | `eu-west-3b` | Public |
| `dev-app-a` | `10.10.11.0/24` | `eu-west-3a` | Private App |
| `dev-app-b` | `10.10.12.0/24` | `eu-west-3b` | Private App |
| `dev-data-a` | `10.10.21.0/24` | `eu-west-3a` | Private Data |
| `dev-data-b` | `10.10.22.0/24` | `eu-west-3b` | Private Data |

All six subnet ranges are inside the VPC CIDR and do not overlap.

---

## 10. Tags

The Day 6 tagging standard was applied to the VPC/subnet resources as appropriate:

```text
Project      = secure-cloud-platform
Environment  = dev
Owner        = platform-team
ManagedBy    = manual
Purpose      = <resource-purpose>
```

---

## 11. Validation Evidence

The AWS VPC resource map showed:

- one VPC with CIDR `10.10.0.0/16`;
- six subnets;
- three subnets in `eu-west-3a`;
- three subnets in `eu-west-3b`;
- one main route table associated with all six subnets;
- one local route;
- zero external network connections at this stage.

This is the expected Day 7 state.

---

## 12. Cost Check

The Day 7 implementation intentionally avoided cost-sensitive resources.

Created:

- VPC
- subnets

Not created yet:

- NAT Gateway
- load balancer
- RDS
- EC2 workload
- custom Internet routing

No temporary billable network appliance was required for Day 7.

---

## 13. Key Learning Outcomes

After Day 7, the learner can explain:

- VPC vs subnet vs host/interface address;
- CIDR prefix meaning;
- subnet address capacity;
- AWS reserved subnet addresses;
- overlapping vs non-overlapping CIDR ranges;
- Availability Zones as failure domains;
- why application/data layers span multiple AZs;
- why a subnet name does not make it public/private;
- routing vs Security Groups/NACLs;
- Security Group stateful behavior vs NACL stateless behavior;
- gateway and Internet Gateway concepts;
- static vs dynamic routing at a conceptual level.

---

## 14. Day 7 Completion Criteria

- [x] DEV VPC CIDR chosen
- [x] DEV VPC created manually
- [x] Six subnets created manually
- [x] Subnets distributed across two AZs
- [x] Public/app/data network intent defined
- [x] CIDR ranges verified as non-overlapping
- [x] DNS settings verified
- [x] Tagging standard applied
- [x] Resource map reviewed
- [x] No Internet Gateway/NAT/paid routing component created prematurely

Day 7 is complete.

---

## Next Step — Day 8

Configure routing and Internet access deliberately:

- Internet Gateway;
- public route table;
- public subnet associations;
- private-route behavior;
- NAT Gateway purpose/cost analysis before any deployment;
- controlled routing validation.
