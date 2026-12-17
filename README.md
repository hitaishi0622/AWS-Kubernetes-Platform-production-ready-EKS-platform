# AWS Kubernetes Platform: Production-Ready EKS Platform

This is a cost-conscious learning project for a secure, repeatable application
deployment path on Amazon EKS. The first workload is a small stateless Python
HTTP service. The Phase 0-5 happy path is deployed in a nonproduction lab; this
is not a production-ready service.

The AWS environment is a nonproduction learning lab, not a production service.
The EKS cluster and CodeBuild deployment runner are live. Helm release `phase2`
is deployed in `eks-platform-demo`, with one ready pod using the immutable
`7079cd252535f34c10ac17d6ab11bd7767835df0` image. The AWS Budget alert is not
a spending cap; keep the lab ephemeral and destroy it after approved exercises.

## Phase 7 status

Phase 7 observability is implemented with a temporary Prometheus/Grafana/
Alertmanager exercise. Metrics Server and the observability stack were verified
live, then removed; the node group was restored to one node. See
[Phase 7 observability](./docs/phase7-observability.md) for setup, alert
delivery, retention, dashboard access, and cleanup.

## Current phase

Phase 0-5 code was merged through
[PR #1](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/pull/1);
[PR #2](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/pull/2)
corrected the GitHub OIDC subject and is also merged. All four required checks
passed on PR #2. Publisher
[run #6](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/49860705346)
published the image to ECR with digest
`sha256:7f91e2039cb316e9ed7d481f682143b765a438b9bede98b7e5bf31fb26cffbdc`.
Deployment
[run #1](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/49861097128)
completed successfully on the VPC-connected runner. The rollout reported
`1/1` available and the pod `1/1 Running`.

The image-publish and namespace-scoped deploy roles use exact
repository/environment OIDC subjects. The Terraform infrastructure role still
has no attached permissions; the generated Autopilot baseline was not attached
because it included wildcard-resource grants and destructive IAM actions. The
live node root volume reports `Encrypted=false`. The user confirmed completing
the budget verification email on 2026-12-16; the Budgets API does not expose
confirmation status. A controlled rollback exercise restored a temporary test
release after a failed image upgrade; the active `phase2` release remained
unchanged. These are tracked lab limitations, not production-ready defaults.

## Run and test the service

Requires Python 3.12 or later.

From the repository root:

```powershell
python -m unittest discover -s app/tests -v
python -m app.server
```

The server listens on `0.0.0.0:8080` by default. Set `PORT` to use another
port.

| Path | Response | Meaning |
|---|---|---|
| `/` | `200` JSON | Confirms the sample service responds |
| `/healthz` | `200` JSON | Liveness: the process is running and can answer HTTP requests |
| `/readyz` | `200` JSON | Readiness: startup is complete and the stateless service can accept traffic |
| Unknown path | `404` JSON | No matching route |

Readiness does not depend on external services or persistent data in this
sample. If dependencies are added later, define their readiness behavior
explicitly rather than making liveness fail for a temporary dependency outage.

## Initial Kubernetes contract

These are the current Helm chart defaults; validate and adjust them against
measured usage before deployment:

- Namespace: `eks-platform-demo`
- Service account: `sample-service`, with token mounting disabled unless needed
- Service: internal `ClusterIP`, port `8080`
- Resource request: `50m` CPU and `64Mi` memory
- Resource limit: `250m` CPU and `128Mi` memory
- Image: use an immutable commit SHA or release tag, not `latest`
- No AWS permissions for the pod unless a concrete feature requires them

The service is intentionally stateless and has no authentication or customer
data. It is a demo workload, not an internet-facing application.

## Container requirements

The Phase 2 image uses a minimal Python 3.12 slim base, runs as a non-root user,
binds to `0.0.0.0:8080`, and starts the server in the foreground so Kubernetes
can manage its lifecycle. It does not include AWS credentials, tokens, local
environment files, or development-only artifacts. The GitHub-hosted build
validates the image without publishing or requiring AWS credentials.

## Project layout

- `app/` - Python HTTP service and tests
- `chart/` - Helm chart, values, and Kubernetes templates
- `infra/` - Terraform modules, lab environment, state bootstrap, and namespace
  bootstrap manifest
- `.github/workflows/` - PR checks, immutable image publishing, and controlled
  lab deployment workflows
- `docs/` - project-document index; architecture and plans currently live at
  the repository root

See [architecture.md](./architecture.md),
[implementation-plan.md](./implementation-plan.md),
[edgecase.md](./edgecase.md), and [eval.md](./eval.md) for the architecture,
phases, failure handling, and phase acceptance criteria.

## Security and cost guardrails

- Never commit AWS credentials, tokens, Terraform state/plans, kubeconfig, or
  secrets.
- Pull-request workflows must not receive AWS credentials.
- Use GitHub OIDC and short-lived AWS roles only from approved refs.
- Terraform apply and destroy must remain manual and approval-gated.
- `main` requires PRs and all four PR workflow checks above. `eks-publish` and
  `eks-lab` are restricted to `main` with no environment reviewers, per the
  user's choice. The user also selected zero required PR approvals.
- The configured USD 40/month budget sends alerts; it does not cap spend or
  automatically stop resources.
- AWS Price List values checked on 2026-12-16: EKS Standard is USD 0.10 per
  cluster-hour, Stockholm `t3.small` Linux is USD 0.0216/hour, a NAT Gateway is
  USD 0.046/hour, an in-use public IPv4 address is USD 0.005/hour, and gp3
  storage is USD 0.0836/GiB-month. The live node root volume is 20 GiB.
- A script-based estimate is about USD 0.70 for four hours and USD 127.67 for
  730 hours of the cluster, one node, NAT Gateway, NAT public IPv4, and 20 GiB
  gp3 volume. It excludes NAT data processing, internet/cross-AZ transfer,
  CodeBuild job time, ECR, S3 state versions, and CloudWatch logs. The
  USD 40/month budget therefore requires an ephemeral lab.
- The current 20 GiB node root volume reports `Encrypted=false`; this is a
  learning-lab limitation and must be addressed before production use.
