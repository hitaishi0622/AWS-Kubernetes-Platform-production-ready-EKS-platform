# Problem Statement

## Project

**AWS Kubernetes Platform: Production-Ready EKS Platform**

## Problem

A Kubernetes cluster by itself does not give developers a safe, repeatable path to deploy applications or operators the tools to observe and recover them. Without shared infrastructure patterns, secure identity, deployment automation, and operating procedures, each service team has to recreate these capabilities and may introduce avoidable security, reliability, and cost risks.

## Goal

Build a reusable AWS platform on Amazon EKS that lets a developer deploy a sample service through a secure CI/CD pipeline and gives operators monitoring, rollback, recovery, and nonproduction cost controls.

## Objectives

1. Provision a multi-Availability-Zone VPC and EKS cluster with Terraform.
2. Package a small sample service as a container and Helm chart.
3. Deploy through GitHub Actions using GitHub OIDC and short-lived AWS role credentials; do not use long-lived AWS access keys in CI.
4. Use EKS Pod Identity for narrowly scoped pod access to AWS services when needed.
5. Configure health checks, resource requests and limits, autoscaling, and Kubernetes network policies.
6. Collect logs and metrics, provide a useful dashboard, and create actionable alerts; add traces if useful for the sample.
7. Document cluster upgrades, application rollback, and backup/restore.
8. Provide cost visibility and a documented way to scale down or destroy nonproduction resources.

## Users

- **Application developer:** deploys a reviewed change without handling long-lived AWS credentials.
- **Platform engineer:** provisions and updates the AWS/Kubernetes foundation through version-controlled infrastructure code.
- **Operator:** monitors service health and follows documented recovery procedures.

## Success criteria

- Terraform can reproducibly create and safely destroy the nonproduction environment.
- A reviewed change builds and publishes a versioned image and deploys it to EKS with Helm through GitHub Actions and OIDC.
- The service has working health/readiness checks, bounded resource usage, and secure Kubernetes defaults.
- Any pod AWS access is through scoped workload identity.
- A dashboard and alerts cover availability, errors, latency, and resource saturation.
- Upgrade, rollback, and backup/restore procedures are documented; exercises are recorded as completed or pending.
- Nonproduction cost controls, a budget alert, and teardown instructions are available.
- A new developer can understand setup, architecture, deployment, access, operations, and current limitations from the repository documentation.

## Scope

### Included

Terraform-managed networking and EKS; sample service and container; Helm packaging; CI/CD; AWS and Kubernetes identity/security controls; observability; operational procedures; nonproduction cost controls.

### Initial boundary

Begin with a nonproduction implementation. This project is not production-ready merely because the initial code exists: production adoption requires decisions and validation for capacity, availability, security, backup retention, data handling, compliance, and account boundaries. The user confirmed a dedicated sandbox account, workload region `eu-north-1`, a USD 40 monthly budget alert, Python for the sample app, and the GitHub repository. The user selected protected `main`, PR review/checks, credential-free PR workflows, OIDC from approved refs, manual approved Terraform apply/destroy, and manual lab deployments. The repository is currently empty, so the policy must be implemented before provisioning. The dashboard/observability stack is not yet chosen; cost planning assumes no Free Tier/credits until verified. No VPC/EKS or application infrastructure has been provisioned; only the budget alert is configured in AWS.

## Cost constraint

This is a personal learning project. Minimize AWS spend with an ephemeral, cost-reduced lab; enable expensive optional components only for focused exercises. Document production-grade high-availability alternatives and their cost/reliability tradeoffs rather than leaving them running continuously.

The USD 40 monthly budget is an alert, not a hard cap. AWS's [published EKS pricing](https://aws.amazon.com/eks/pricing/) lists a standard-support control-plane fee of USD 0.10 per hour (approximately USD 73 for 730 hours of continuous operation, checked 2026-12-14), before worker and networking charges. The cluster must be ephemeral, and detailed costs must be reviewed before each apply.
## Principles

- Prefer temporary credentials, least privilege, encryption, and reviewed infrastructure changes.
- Keep secrets and generated state out of source control.
- Review expected AWS charges before provisioning and keep teardown practical.
- Keep `kubectl` within one minor version of the target EKS control plane.
