# Project Context

**Last updated:** 2026-12-14 (Asia/Calcutta)

## Project intent

Start an AWS Kubernetes platform project from a clean implementation baseline, using this document and `PROBLEM-STATEMENT.md` as shared context. The goal is a reusable, production-oriented Amazon EKS platform with a secure service deployment path and documented operations.

## Current project status

- User asked to restart implementation from the beginning with more project context.
- The project folder initially contained planning documents only. Phase 1 has now added a local Python app scaffold and tests and initialized a local Git repository on `main`; no VPC/EKS infrastructure is present.
- No VPC/EKS or application infrastructure has been provisioned. The USD 40/month AWS Budget alert is the only project resource created in AWS; there is no EKS cluster or app deployment.
- Docker Desktop is not installed. Local Docker is optional: GitHub-hosted runners are the planned environment for building container images. Docker/WSL troubleshooting is not part of the project plan and must not block implementation.
- Phase 0 decisions recorded: the user confirmed the AWS account is a dedicated sandbox; the active SSO identity was verified in that account. The workload region is `eu-north-1`, the monthly budget alert is USD 40, the sample app language is Python, and the proposed cost-reduced lab topology was accepted.
- The GitHub repository URL is confirmed and reachable, but it currently has no advertised HEAD branch. Initial repository content/branch creation remains part of implementation.
- The AWS Budget `eks-platform-lab-monthly-cost` was created in the Budgets API region `us-east-1` for USD 40/month, with actual-spend alerts at 50%, 80%, and 100%, plus a 100% forecast alert. The notification address is configured in AWS and intentionally not recorded in this file. Confirm the subscription if AWS prompts for it; do not trigger spending just to test an alert. This alert does not cap or stop charges.
- The account-plan API returned no account-plan record; the user chose the conservative assumption of no available Free Tier/credits. Do not include credits in cost estimates unless later verified.
- AWS's [published EKS pricing](https://aws.amazon.com/eks/pricing/) lists a standard-support cluster fee of USD 0.10/hour. At an approximate 730 hours/month, the control plane alone is about USD 73/month, before nodes, NAT, storage, IP, data transfer, or observability. The USD 40 ceiling therefore requires an ephemeral lab; do not leave EKS running continuously. Pricing checked 2026-12-14.
- Phase 0 decisions are complete. The user accepted protected `main`, PR review and checks, no AWS credentials in PR workflows, OIDC from approved `main`, manual approval-gated Terraform apply/destroy, image publication after merge, and manual lab deployments. The repository is empty, so these controls remain to be implemented before CI/CD.
- Phase 1 local scaffold is implemented: standard-library Python HTTP service, health/readiness endpoints, four integration tests, `.gitignore`, README, and phase directories. All four tests and a live endpoint smoke test passed with Python 3.12.10.
- The local `main` branch has `origin` set to the confirmed GitHub repository. The GitHub repository is public but currently has no branches; no commit or push has been made, and remote branch protections are not configured.

## Local tools confirmed by the user

| Tool | Confirmed version / status |
|---|---|
| Windows | Windows 11, reported build `22621.819` |
| AWS CLI | `2.43.7` |
| kubectl | `1.37.4` |
| Terraform | `1.17.3` |
| Helm | `4.3.3` |
| Git | `2.56.1.windows.2` |
| Python | 3.12.10 installed for local app development and tests |
| Docker | Not installed / not available on PATH; not required for the planned hosted-runner build |

## AWS access and settings

- AWS CLI profile `eks-project` uses IAM Identity Center SSO and successfully authenticated as an assumed `AWSReservedSSO_AdministratorAccess` role, not root.
- IAM Identity Center region: `eu-north-1`.
- CLI default resource region: `us-east-1`; confirmed EKS workload region: `eu-north-1`.
- The assigned `AdministratorAccess` permission set is broad. Confirm this is an isolated project sandbox before provisioning; later narrow routine access and use purpose-specific deployment roles.
- Do not store or commit access tokens, credentials, kubeconfig secrets, or Terraform state.

## Current decisions / proposals

- Infrastructure: Terraform.
- Kubernetes platform: Amazon EKS.
- App deployment packaging: Helm.
- CI/CD proposal: GitHub Actions with OIDC and short-lived AWS credentials.
- Workload identity proposal: EKS Pod Identity when the sample needs AWS API access.
- Sample app language: Python.
- GitHub repository: `https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform` (public; no branches currently exist; default branch metadata is `main`).
- GitHub/AWS change policy: protect `main`; require PR review and checks; keep PR workflows credential-free; use narrowly scoped OIDC roles only from approved `main`; manually trigger and approve Terraform apply/destroy; publish images after merge and manually trigger lab deployments.
- First target: nonproduction environment. Add autoscaling, health probes, resource limits, network policy, observability, recovery runbooks, and teardown/cost controls in planned stages.
- Cost preference: this is a personal learning project; minimize gross and out-of-pocket AWS spend. Use an ephemeral, cost-reduced lab while documenting the production-grade topology and its tradeoffs.
- Accepted lab topology: one EKS cluster in one region, two-AZ VPC, private workers, one shared NAT Gateway as a documented lab tradeoff, restricted EKS API access, bounded small managed node group (node count/type still to be cost-reviewed), ClusterIP/port-forward, and no public load balancer by default.
- Monthly cost-alert threshold: USD 40 for the dedicated sandbox account. Because this is lower than the approximate cost of a continuously running EKS control plane alone, run the lab only for planned sessions and destroy it afterward. Build container images on GitHub-hosted runners; local Docker setup is optional.
- Enable optional cost-driving pieces (extra NAT Gateways, ALB, managed metrics/tracing, backups) only for focused exercises; destroy them afterward and verify no billable leftovers.

## Open choices

- Initial branch/protection setup for the currently empty GitHub repository.
- Exact sample service behavior and health-check implementation.
- Observability stack and backup target.
- GitHub Actions workflow details for hosted image builds and deployment.

## Context maintenance

Update this file when a decision is made, setup status changes, or a milestone completes. Keep it factual and concise. Record blockers and explicit user preferences.
