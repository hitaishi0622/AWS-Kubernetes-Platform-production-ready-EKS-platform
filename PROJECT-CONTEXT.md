# Project Context

**Last updated:** 2026-12-17 (Asia/Calcutta)

## Project intent

Start an AWS Kubernetes platform project from a clean implementation baseline, using this document and `PROBLEM-STATEMENT.md` as shared context. The goal is a reusable, production-oriented Amazon EKS platform with a secure service deployment path and documented operations.

## Current project status

- Phase 0-5 implementation is merged to protected `main` through PR #1. PR #2 fixed the GitHub OIDC subject mismatch and is merged as `7079cd252535f34c10ac17d6ab11bd7767835df0`. All four required checks passed on PR #2.
- Publisher run [#6](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/49860705346) succeeded on `main`, publishing ECR tag `7079cd252535f34c10ac17d6ab11bd7767835df0` with digest `sha256:7f91e2039cb316e9ed7d481f682143b765a438b9bede98b7e5bf31fb26cffbdc`. Deployment run [#1](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/49861097128) succeeded through the VPC-connected CodeBuild runner; Helm release `phase2` is deployed in `eks-platform-demo` with one `1/1 Running` pod.
- A controlled rollback test used a separate temporary release in `eks-platform-demo`: upgrade to a nonexistent ECR tag exited with status 1, Helm rolled back to the known-good image, and the active `phase2` release remained `1/1 Running`. The temporary release was removed.
- GitHub `main` requires PRs, zero approvals, and no bypass/force-push/deletion; it requires `App tests`, `Container build`, `Helm lint and render`, and `Terraform format and validate`. Both `eks-publish` and `eks-lab` environments are main-only with no required reviewers, per user choice. These are deliberate deviations from the original review policy.
- The user confirmed the account is a dedicated sandbox. AWS CLI profile `eks-project` uses IAM Identity Center SSO and currently resolves to account `237468938923`; workload region is `eu-north-1`. The assigned AdministratorAccess identity is broad.
- The AWS Budget `eks-platform-lab-monthly-cost` is USD 40/month, with actual alerts at 50%, 80%, and 100%, plus a 100% forecast alert. The user confirmed completing the budget verification email on 2026-12-16; the API does not expose confirmation status. The budget does not cap or stop charges.
- No Free Tier/credit record was returned by the account-plan API; cost estimates assume no credits. On 2026-12-16, AWS Price List values were EKS Standard USD 0.10/cluster-hour, Stockholm `t3.small` Linux USD 0.0216/hour, NAT Gateway USD 0.046/hour, in-use public IPv4 USD 0.005/hour, and gp3 USD 0.0836/GiB-month. A Python calculation estimates USD 0.70 for four hours and USD 127.67 for 730 hours with one cluster, one node, one NAT Gateway, one public IPv4, and a 20 GiB gp3 volume. NAT data processing/transfer, CodeBuild time, ECR, S3 state versions, and CloudWatch logs are excluded.
- Live EKS state: `eks-platform-lab` is ACTIVE on Kubernetes `1.37`, with private endpoint access and public API CIDR `49.206.19.153/32`. The node group is ACTIVE with one Ready `t3.small` node and `1/1/2` min/desired/max. CoreDNS, VPC CNI, and kube-proxy are ACTIVE.
- The EKS public API remains restricted to `49.206.19.153/32`; private access is enabled. The live replacement node root volume is 20 GiB gp3 and is encrypted.
- The CodeBuild deployment runner uses the AVAILABLE `new-connection-git` connection ending in `256386ef-7853-4b33-8d62-584e58f11ca0`; its workflow-job webhook is ACTIVE. Another AVAILABLE connection ending in `1748d953-9156-41fd-bf89-14cf4c150a43` is not selected by the runner.
- The deploy IAM role has ECR `DescribeImages` scoped to `eks-platform-sample` and namespace-scoped EKS edit access. Publisher/deploy/infrastructure roles now use exact ID-qualified OIDC subjects. The infrastructure role still has no attached permissions. The Autopilot baseline included wildcard resources and destructive IAM actions; it was not attached.
- Phase 3 infrastructure automation is complete. PR #6 and PR #7 added and
  corrected the protected Terraform workflow. A temporary inline role policy
  resolved the managed-policy size limitation. Protected run #15 created
  launch template `lt-0b976e7eaddfff87b`, replaced
  `eks-platform-lab-nodes` with `eks-platform-lab-nodes-encrypted`, and deleted
  the old node group. The replacement node is Ready and the sample pod remains
  `1/1 Running`. Root volume `vol-0344102e0a99494a2` is encrypted. The
  temporary inline policy was deleted and `infrastructure_managed_policy_arns`
  remains empty. The cluster and worker continue to incur charges.
- Phase 6 workload hardening is implemented and live. VPC CNI network
  policy enforcement is enabled and the `aws-eks-nodeagent` runs with
  `--enable-network-policy=true`. The namespace uses restricted Pod Security
  Admission, the chart uses default-deny ingress/egress policies, same-namespace
  service traffic succeeds, cross-namespace traffic is denied, external egress
  is denied, and the sample pod remains `1/1 Running` without AWS permissions.
  Pod Identity is not applicable because the app makes no AWS API calls.
- Phase 7 observability is implemented and verified as a temporary exercise.
  Metrics Server and the Prometheus/Grafana/Alertmanager stack returned live
  node/pod metrics and the sample dashboard. Prometheus loaded the availability
  rule. Alertmanager delivered a unique test alert to the temporary webhook.
  The stack was removed and the node group was restored to desired size one.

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
- CI/CD: GitHub Actions with OIDC and short-lived AWS credentials.
- Workload identity proposal: EKS Pod Identity when the sample needs AWS API access.
- Sample app language: Python.
- GitHub repository: `https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform` (public; `main` is published and requires PRs).
- GitHub/AWS change policy: `main` requires PRs with zero approvals, no bypass, and all four PR checks. Both privileged environments allow only `main` and have no required reviewers by user choice. Keep PR workflows credential-free; use narrowly scoped OIDC roles only from approved `main`; manually trigger and approve Terraform apply/destroy; publish images after merge and manually trigger lab deployments.
- First target: nonproduction environment. Add autoscaling, health probes, resource limits, network policy, observability, recovery runbooks, and teardown/cost controls in planned stages.
- Cost preference: this is a personal learning project; minimize gross and out-of-pocket AWS spend. Use an ephemeral, cost-reduced lab while documenting the production-grade topology and its tradeoffs.
- Accepted lab topology: one EKS cluster in one region, two-AZ VPC, private workers, one shared NAT Gateway as a documented lab tradeoff, restricted EKS API access, bounded small managed node group (node count/type still to be cost-reviewed), ClusterIP/port-forward, and no public load balancer by default.
- Monthly cost-alert threshold: USD 40 for the dedicated sandbox account. Because this is lower than the approximate cost of a continuously running EKS control plane alone, run the lab only for planned sessions and destroy it afterward. Build container images on GitHub-hosted runners; local Docker setup is optional.
- Enable optional cost-driving pieces (extra NAT Gateways, ALB, managed metrics/tracing, backups) only for focused exercises; destroy them afterward and verify no billable leftovers.

## Open choices

- Review a narrowly scoped infrastructure-role policy; do not attach the
  generated Autopilot baseline.
- Observability stack and backup target.
- Phase 6-7 are implemented. Complete Phase 8 and destroy the ephemeral lab when finished.

## Context maintenance

Update this file when a decision is made, setup status changes, or a milestone completes. Keep it factual and concise. Record blockers and explicit user preferences.
