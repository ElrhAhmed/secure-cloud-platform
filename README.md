# Secure Three-Tier Platform on AWS

[![Terraform checks](https://github.com/ElrhAhmed/secure-cloud-platform/actions/workflows/terraform-ci.yml/badge.svg)](https://github.com/ElrhAhmed/secure-cloud-platform/actions/workflows/terraform-ci.yml)

A highly available web platform deployed on AWS, with only its load balancer exposed to the Internet. Servers and database stay private, no one logs in with SSH keys, and the entire environment is defined, tested and deployed as code with Terraform.

It runs AtlasDesk, an IT service desk whose request queue is stored in a private PostgreSQL database.

![AtlasDesk running on AWS behind the load balancer](screenshots/00-live-application.png)

**Built with:** Terraform · VPC · Application Load Balancer · EC2 · RDS PostgreSQL · S3 · IAM · Secrets Manager · Systems Manager · CloudWatch · CloudTrail · GitHub Actions · Python

## The problem

Many cloud applications start with convenient shortcuts: servers with public IPs, open SSH ports, database passwords in configuration files and resources created by hand. Each one makes the system easier to attack, harder to audit and difficult to rebuild.

## The solution

I designed and deployed this platform to remove those shortcuts while running the application across two separate AWS Availability Zones.

| Risk | How the platform addresses it |
|---|---|
| Servers exposed to the Internet | Only the load balancer is public. Servers and database have no public IP. |
| Stolen SSH keys | There are none. Administrators connect through AWS Session Manager. |
| Leaked database passwords | AWS generates the password and stores it in Secrets Manager. It never appears in the code. |
| Excessive permissions | The servers' IAM role can read one storage object and one secret, and be managed through Systems Manager. |
| Failure of an application server | Two servers run in separate zones, and the load balancer sends traffic only to healthy ones. |
| Failure of the database or its zone | RDS keeps a synchronized standby in the second zone and switches to it automatically. |
| Undetected activity | Network traffic and AWS API calls are logged, and alarms track application and database health. |
| Manual configuration errors | Terraform defines every resource, and automated checks run on each change. |

## Architecture

![AWS architecture: users reach a public load balancer, which forwards traffic to private application servers in two Availability Zones, connected to an isolated PostgreSQL database](docs/architecture.png)

**How a request travels**

1. **Users reach the load balancer**, the only public entry point.
2. **The load balancer forwards the request** to a healthy application server in a private subnet.
3. **The application shows requests stored in the database**, which only the application servers can reach, over TLS. Its subnets have no route to the Internet.

**Behind the scenes:** servers reach outward through the NAT gateway in their own zone, administrators connect through Session Manager, and logs flow to CloudWatch and CloudTrail.

## Deployed on AWS

Terraform created all 82 resources in the Paris region. These screenshots come from the live deployment.

| | |
|---|---|
| **82 resources deployed with Terraform**<br/>![Terraform apply](screenshots/01-terraform-apply.png) | **Network across two zones**<br/>![VPC resource map](screenshots/02-vpc-resource-map.png) |
| **Both application servers healthy**<br/>![Target health](screenshots/03-target-health.png) | **Public load balancer across two zones**<br/>![Load balancer details](screenshots/04-load-balancer.png)<br/>**Refreshing the page switches servers**<br/>![Page footer served by app_a, then app_b](screenshots/09-load-balancing.png) |
| **Servers without public IPs**<br/>![EC2 instances](screenshots/05-ec2-private.png) | **Encrypted database with a standby in the second zone**<br/>![RDS configuration](screenshots/06-rds-multi-az.png) |
| **Security controls verified from inside**<br/>![Diagnostics](screenshots/07-ssm-diagnostics.png) | **Monitoring active**<br/>![CloudWatch alarms](screenshots/08-cloudwatch-alarms.png) |

## Quality and testing

GitHub Actions checks every pull request automatically:

- **18 Terraform tests** covering network isolation, permissions, encryption and monitoring
- **Checkov security scan** of the infrastructure code
- **Application tests** and a scan for exposed secrets

## Key decisions

- **One NAT gateway per zone.** It costs more than sharing one, but a zone failure cannot cut outbound access for the other.
- **AWS-managed database credentials.** Terraform never handles the password, so it cannot leak through code or state files.
- **The web process never touches credentials.** A separate background job reads the database every minute and hands the page plain data, so a flaw in the web server does not expose the database password.
- **Standby database in a second zone.** It roughly doubles the database cost, but a zone failure does not require a manual restore.
- **HTTPS-ready load balancer.** Attaching a certificate enables HTTPS with modern TLS and redirects all HTTP traffic to it.

## Author

**Ahmed Elrhorba** · [GitHub](https://github.com/ElrhAhmed)
