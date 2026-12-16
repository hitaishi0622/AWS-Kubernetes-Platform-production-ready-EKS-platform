# Project Context

**Last updated:** 2026-12-16 (Asia/Calcutta)

## Project intent

Start an AWS Kubernetes platform project from a clean implementation baseline, using this document and `PROBLEM-STATEMENT.md` as shared context. The goal is a reusable, production-oriented Amazon EKS platform with a secure service deployment path and documented operations.

## Current project status

- The Phase 0-5 implementation is committed as `e534135` on pushed branch `phase0-5-completion`; PR #1 is open. Remote `main` is still at `de40aa8c57af2855f3cef5bb0c676dcff64c2e63`.
- Local tests pass: four Python integration tests, Helm lint/render, Terraform formatting, and validation of bootstrap and lab configurations. The local workflows include credential-free PR checks, immutable image publishing, and manual Helm deployment. Hosted GitHub validation has not run.
- GitHub `main` now requires PRs, with zero approvals and no bypass/force-push/deletion. It requires the four PR checks (`App tests`, `Container build`, `Helm lint and render`, and `Terraform format and validate`); all four passed on PR #1's implementation commit. The documentation update will trigger a fresh check run. The `eks-publish` and `eks-lab` environments do not exist. The user chose zero required PR approvals and no external reviewer, a deliberate deviation from the original review policy. Environment restrictions remain to be configured.
- The user confirmed the account is a dedicated sandbox. AWS CLI profile `eks-project` uses IAM Identity Center SSO and currently resolves to account `237468938923`; workload region is `eu-north-1`. The assigned AdministratorAccess identity is broad.
- The AWS Budget `eks-platform-lab-monthly-cost` is USD 40/month, with actual alerts at 50%, 80%, and 100%, plus a 100% forecast alert. AWS reports one email subscriber per threshold but does not expose email-confirmation status. The budget does not cap or stop charges.
- No Free Tier/credit record was returned by the account-plan API; cost estimates assume no credits. On 2026-12-16, AWS Price List values were EKS Standard USD 0.10/cluster-hour, Stockholm `t3.small` Linux USD 0.0216/hour, NAT Gateway USD 0.046/hour, in-use public IPv4 USD 0.005/hour, and gp3 USD 0.0836/GiB-month. A Python calculation estimates USD 0.70 for four hours and USD 127.67 for 730 hours with one cluster, one node, one NAT Gateway, one public IPv4, and a 20 GiB gp3 volume. NAT data processing/transfer, CodeBuild time, ECR, S3 state versions, and CloudWatch logs are excluded.
- Live EKS state: `eks-platform-lab` is ACTIVE on Kubernetes `1.37`, with private endpoint access and public API CIDR `49.206.19.153/32`. The node group is ACTIVE with one Ready `t3.small` node and `1/1/2` min/desired/max. CoreDNS, VPC CNI, and kube-proxy are ACTIVE.
- The ECR repository `eks-platform-sample` has no images. Namespace `eks-platform-demo` exists but has no workload or Helm release. The live node root volume is 20 GiB gp3 and reports `Encrypted=false`; treat this as a lab limitation, not a production-ready setting.
- The CodeBuild deployment runner uses the AVAILABLE `new-connection-git` connection ending in `256386ef-7853-4b33-8d62-584e58f11ca0`; its workflow-job webhook is ACTIVE. Another AVAILABLE connection ending in `1748d953-9156-41fd-bf89-14cf4c150a43` is not selected by the runner.
- The deploy IAM role has ECR `DescribeImages` scoped to `eks-platform-sample` and namespace-scoped EKS edit access. The infrastructure role has no attached permissions. An isolated Terraform plan was analyzed by IAM Policy Autopilot, but its generated baseline included wildcard resources and destructive IAM actions; it was not attached and its temporary plan files were removed.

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
- GitHub repository: `https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform` (public; `main` is published and requires PRs).
- GitHub/AWS change policy: `main` requires PRs with zero approvals, no bypass, and all four PR checks. Keep PR workflows credential-free; use narrowly scoped OIDC roles only from approved `main`; manually trigger and approve Terraform apply/destroy; publish images after merge and manually trigger lab deployments. Environment approval policy remains to be decided.
- First target: nonproduction environment. Add autoscaling, health probes, resource limits, network policy, observability, recovery runbooks, and teardown/cost controls in planned stages.
- Cost preference: this is a personal learning project; minimize gross and out-of-pocket AWS spend. Use an ephemeral, cost-reduced lab while documenting the production-grade topology and its tradeoffs.
- Accepted lab topology: one EKS cluster in one region, two-AZ VPC, private workers, one shared NAT Gateway as a documented lab tradeoff, restricted EKS API access, bounded small managed node group (node count/type still to be cost-reviewed), ClusterIP/port-forward, and no public load balancer by default.
- Monthly cost-alert threshold: USD 40 for the dedicated sandbox account. Because this is lower than the approximate cost of a continuously running EKS control plane alone, run the lab only for planned sessions and destroy it afterward. Build container images on GitHub-hosted runners; local Docker setup is optional.
- Enable optional cost-driving pieces (extra NAT Gateways, ALB, managed metrics/tracing, backups) only for focused exercises; destroy them afterward and verify no billable leftovers.

## Open choices

- Confirm all four required PR checks pass on the open PR.
- Decide whether `eks-publish` and `eks-lab` require an environment approver,
  while restricting both to `main`.
- Review and authorize a safely scoped policy for the GitHub infrastructure
  role; do not attach the generated Autopilot baseline.
- Observability stack and backup target.
- GitHub-hosted PR and image-publish workflow runs, then the manual lab deploy.

## Context maintenance

Update this file when a decision is made, setup status changes, or a milestone completes. Keep it factual and concise. Record blockers and explicit user preferences.
