# Secure Cloud Platform — Project Notebook

## Purpose

This notebook captures concise, high-value concepts learned during the **Enterprise Secure Cloud Platform + Cloud SOC** project.

It is intentionally different from the formal project documentation and evidence files. The goal is to build a personal reference for:

- future technical interviews;
- cloud architecture revision;
- security concepts;
- Terraform/IaC lessons;
- troubleshooting patterns;
- Cloud SOC and incident-response lessons;
- AWS ↔ OCI concept transfer.

Only useful, reusable notions should be added here. Avoid copying documentation verbatim.

---

## How to use this notebook

When an important notion appears during the project, capture it in a compact format:

```markdown
### Concept

**Definition:**

**Why it matters:**

**Example / architecture context:**

**Interview takeaway:**
```

---

# Identity & Access Management

## Root user vs IAM identities

**Definition:**  
The AWS root user is the account-owner identity and has extremely broad account-level authority. IAM identities are separate identities whose permissions are defined through policies and roles.

**Why it matters:**  
Root credentials should not be used for routine engineering work. Daily administration should use an appropriately authorized identity with only the permissions needed for the job.

**Security principle:**  
The more powerful an identity is, the less frequently it should be used.

**Compromise impact:**  
If root credentials are compromised, the potential impact is account-wide. If a narrowly privileged identity is compromised, the attacker's possible actions are limited by that identity's permissions.

**Interview takeaway:**  
Use the root user only for exceptional/account-level operations, protect it strongly with MFA, and use least-privileged IAM identities or roles for routine work.

---

## Attack surface vs blast radius

**Attack surface:**  
The total set of possible entry points an attacker could try to exploit to gain access to a system. Examples include Internet-facing services, open ports, exposed APIs, login interfaces, credentials, public storage, vulnerable software, and unnecessary administrative endpoints.

**Blast radius:**  
The amount of damage or scope of impact possible after an attacker has already gained access. It depends on the compromised identity's permissions, reachable systems, network segmentation, data access, and available privileges.

**Key distinction:**

- Reducing **attack surface** makes it harder for an attacker to get in.
- Reducing **blast radius** limits what an attacker can do after getting in.

**AWS example:**  
Removing an unnecessary public SSH port reduces the **attack surface** because there is one less Internet-accessible entry point.

Giving a Developer only the IAM permissions required for DEV reduces the **blast radius** because, if that identity is compromised, the attacker cannot automatically administer PROD.

**Architecture lesson:**  
Strong cloud security should address both:

1. minimize unnecessary exposure;
2. assume compromise is still possible and limit its impact through least privilege, segmentation, and isolation.

**Interview takeaway:**  
Attack surface answers **“How can an attacker get in?”** while blast radius answers **“How much damage can they do once they are in?”** Least privilege primarily reduces blast radius; removing unnecessary exposure primarily reduces attack surface.

---

## Principle of least privilege

**Definition:**  
Grant an identity only the permissions required to perform its legitimate responsibilities, and no more.

**Why it matters:**  
Least privilege limits accidental changes, insider misuse, and the impact of compromised credentials.

**Architecture example:**  
A Developer may need broad permissions in DEV but should not automatically receive unrestricted production administration.

**Interview takeaway:**  
Least privilege is not only about denying access. It is about matching permissions to actual responsibilities and continuously removing unnecessary capabilities.

---

# Networking

## Resource names vs tags

**Resource name:**  
A human-readable identifier that helps engineers recognize a resource, for example `dev-vpc` or `prod-app-server`.

**Tag:**  
Structured metadata attached to a resource as key/value pairs, for example `Environment=dev`, `Project=secure-cloud-platform`, or `ManagedBy=terraform`.

**Key difference:**  
A resource name is mainly for people. Tags are structured metadata that can be used by cloud tooling and operational processes for filtering, cost allocation, automation, governance, ownership, and cleanup.

**Important caution:**  
Tags are not automatically more trustworthy than names. Both names and tags can be configured incorrectly. For example:

```text
Name = dev-vpc
Environment = prod
```

This is not a valid source-of-truth relationship; it is a configuration inconsistency that should be detected and corrected.

**Architecture example:**  
For the DEV VPC, a consistent naming/tagging model could be:

```text
Name        = dev-vpc
Project     = secure-cloud-platform
Environment = dev
Owner       = platform-team
ManagedBy   = manual
Purpose     = dev-network
```

Later, when Terraform manages the resource, `ManagedBy` can change to `terraform`.

**Why it matters:**  
Tags let teams answer operational questions such as: Which environment is this in? Who owns it? Which project pays for it? Can it be safely deleted? Was it created manually or by IaC?

**Interview takeaway:**  
Names improve readability; tags provide structured metadata that supports operations, FinOps, governance, automation, and cleanup. Do not treat tags as inherently correct—consistency must be enforced.

---

## Public vs private subnet

**Core idea:**  
A subnet is not public or private because of its name. Its routing and the resources' addressing determine its effective Internet reachability.

**Public subnet:**  
A subnet whose route table has a default route such as `0.0.0.0/0` to an Internet Gateway. A resource also needs a public IPv4 address or equivalent public-facing endpoint to communicate directly with the Internet.

**Private subnet:**  
A subnet with no direct route to an Internet Gateway. A private workload can still have outbound Internet access through a NAT device/gateway, while remaining unreachable for unsolicited inbound Internet connections.

**Interview takeaway:**  
Public/private is a routing property, not a naming property. A subnet named `private-app-a` with `0.0.0.0/0 -> IGW` is not behaving like a private subnet.

---

## Security Group vs NACL vs firewall

**Security Group (SG):**  
A stateful virtual firewall applied to AWS network interfaces/resources. It controls allowed inbound and outbound traffic. Security Groups contain allow rules; return traffic for an established allowed flow is automatically permitted.

**Network ACL (NACL):**  
A stateless packet-filtering control applied at the subnet boundary. It supports both allow and deny rules, and inbound and outbound directions must be considered separately.

**Traditional firewall:**  
A broader networking term for a system that filters traffic according to security policy. Firewalls may be host-based, network appliances, cloud-native controls, stateful, stateless, Layer 3/4, or application-aware. In AWS, Security Groups and NACLs are two cloud-native firewall-like controls at different scopes.

**Stateful means:**  
The control remembers connection state. If a client is allowed to initiate a connection, the return traffic for that connection is automatically recognized and allowed.

Example:

```text
Client -> App TCP/443   ALLOWED
App -> Client response  automatically recognized as return traffic
```

**Stateless means:**  
The control evaluates packets independently and does not remember the session. You must design both inbound and outbound rules explicitly, including return-path traffic such as ephemeral ports when relevant.

**Key comparison:**

| Property | Security Group | NACL |
|---|---|---|
| Scope | Network interface/resource | Subnet |
| Stateful | Yes | No |
| Allow rules | Yes | Yes |
| Explicit deny rules | No | Yes |
| Return traffic | Automatically tracked | Must be allowed by rules |
| Typical use | Workload-level least privilege | Subnet-level coarse guardrail |

**Interview takeaway:**  
Security Groups are stateful workload-level controls; NACLs are stateless subnet-level controls. Use Security Groups as the primary least-privilege mechanism and NACLs as an additional subnet-boundary control where justified.

---

## Routing: what it is and common routing protocols

**Routing:**  
The process of deciding where a packet should be sent next so it can reach its destination network.

A route typically contains:

```text
Destination network -> next hop / target
```

Example in AWS:

```text
10.10.0.0/16 -> local
0.0.0.0/0    -> Internet Gateway
```

**Static routing:**  
Routes are configured manually or by infrastructure configuration. AWS VPC route tables are primarily configured this way by the user/control plane.

**Dynamic routing:**  
Routers exchange network reachability information using routing protocols and adapt when topology changes.

**Famous routing protocols:**

- **BGP (Border Gateway Protocol):** inter-domain routing protocol used heavily on the Internet and for cloud/VPN/direct-connect style routing. It exchanges prefixes and path attributes between autonomous systems.
- **OSPF (Open Shortest Path First):** link-state interior gateway protocol commonly used inside enterprise networks. It computes shortest paths using a topology database.
- **IS-IS:** another link-state interior gateway protocol, common in service-provider/core networks.
- **RIP (Routing Information Protocol):** older distance-vector protocol based mainly on hop count; simple but limited and uncommon in modern large networks.

**Important AWS distinction:**  
Inside a VPC, you normally work with AWS route tables rather than running OSPF or RIP yourself. BGP becomes especially relevant when connecting AWS to external networks through services such as Site-to-Site VPN or Direct Connect.

**Interview takeaway:**  
A route table answers “for this destination prefix, where do I send the packet next?” Static routing is configured directly; dynamic routing protocols such as BGP and OSPF exchange reachability information automatically.

---

## Subnet as a network identifier

**Definition:**  
A subnet is a logical IP network segment, not a server or device.

For example:

```text
10.10.1.0/24
```

identifies an entire subnet/address range. Individual resources inside it receive host/interface addresses such as:

```text
10.10.1.25
10.10.1.42
```

So:

```text
10.10.1.0/24 = network segment
10.10.1.25   = an address assigned to a network interface/resource
```

**Important distinction:**  
The subnet CIDR describes the network boundary and available address space. It does not represent an EC2 instance, router, database, or other single device.

**Interview takeaway:**  
A subnet is a network, not a host. Hosts/interfaces receive addresses from the subnet's address range.

---

## Gateway concept and AWS Internet Gateway

**Generic gateway:**  
A gateway is a network component that provides a path from one network or routing domain to another. A host/router sends traffic to a gateway when the destination is outside the directly reachable local network.

**AWS Internet Gateway (IGW):**  
A horizontally scaled AWS-managed VPC component that enables communication between a VPC and the public Internet when the required routes and addressing are present.

Typical path:

```text
Internet
   |
Internet Gateway
   |
VPC route table
   |
Public subnet/resource
```

**Why diagrams often draw the IGW outside the VPC box:**  
The placement is conceptual. The Internet Gateway is attached to the VPC and represents the boundary/edge connection between the VPC routing domain and the Internet. Drawing it on the edge or just outside the VPC visually communicates that it bridges the VPC to an external network.

It does not mean the IGW is an EC2 appliance physically sitting somewhere outside your AWS account. It is an AWS-managed logical component attached to the VPC.

**Critical point:**  
Attaching an IGW alone does not make every resource public. Internet connectivity also requires the correct route table and, for direct IPv4 Internet communication, appropriate public addressing and security rules.

**Interview takeaway:**  
A gateway connects routing domains. In AWS, the Internet Gateway is attached to the VPC boundary and provides a route toward/from the Internet, but routing, addressing, and security controls still determine whether a workload is actually reachable.

---

## Interview question — Why must a NAT Gateway be placed in a public subnet?

**Question:**  
Why is an AWS NAT Gateway normally deployed in a public subnet instead of a private subnet?

**Answer:**  
Because the NAT Gateway needs a route to an **Internet Gateway** so it can forward outbound Internet-bound traffic on behalf of workloads in private subnets. A public subnet has a route such as `0.0.0.0/0 -> Internet Gateway`, which gives the NAT Gateway a path to the Internet.

The private workload itself does not route directly to the Internet Gateway. Instead, its private route table points Internet-bound traffic to the NAT Gateway:

```text
Private app subnet
0.0.0.0/0 -> NAT Gateway

Public subnet containing NAT Gateway
0.0.0.0/0 -> Internet Gateway
```

The full path is:

```text
Private workload
      |
      | outbound Internet traffic
      v
NAT Gateway
(public subnet)
      |
      v
Internet Gateway
      |
      v
Internet
```

**Why this preserves a private workload model:**  
The private instance can initiate outbound IPv4 connections, but arbitrary Internet clients do not get a direct route through the NAT Gateway to initiate new connections to that private instance.

**Important correction:**  
The NAT Gateway is not placed in a public subnet primarily because of compromise containment. Its placement is a **routing requirement**: it needs Internet Gateway reachability to perform Internet egress for private workloads.

**Interview takeaway:**  
A private subnet routes Internet-bound traffic to a NAT Gateway; the NAT Gateway sits in a public subnet because it needs its own route to the Internet Gateway. The NAT provides outbound Internet access without giving the private workload a direct Internet route.

---

> Concepts will be added as we progress through VPC, subnets, routing, Security Groups, NACLs, load balancing, and private application/data layers.

---

# Terraform / Infrastructure as Code

> Concepts will be added as we move into the Terraform phase.

---

# Cloud Security

> Preventive controls, encryption, secrets, guardrails, and IaC-security lessons will be added here.

---

# Detection & Incident Response

> CloudTrail, CloudWatch, VPC Flow Logs, GuardDuty, investigation workflows, timelines, containment, and remediation lessons will be added here.

---

# AWS ↔ OCI Concept Mapping

> Cross-cloud mappings will be added during the OCI transfer phase.

---

# Interview Quick Revision

Use this section later for short questions and concise answers that can be reviewed before interviews.
