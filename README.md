# AWS Kubernetes Platform: Production-Ready EKS Platform

This is a cost-conscious learning project for a secure, repeatable application
deployment path on Amazon EKS. The first workload is a small stateless Python
HTTP service. The broader project will add Terraform, Helm, GitHub Actions with
OIDC, monitoring, recovery exercises, and cost-safe teardown in later phases.

The initial environment is a nonproduction learning lab, not a production
service. No VPC or EKS cluster has been provisioned. The AWS Budget alert is
not a spending cap; create cloud resources only for planned exercises and
destroy them afterward.

## Current phase

Phase 1 defines the service contract and repository layout. The application uses
only the Python standard library, so it has no third-party package
dependencies. Local Docker is optional; image builds are planned for
GitHub-hosted runners.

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

These are starting defaults for the later Helm phase; validate and adjust them
against measured usage before deployment:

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

The Phase 2 image should use a currently supported, minimal Python base image,
run as a non-root user, bind to `0.0.0.0:8080`, and start the server in the
foreground so Kubernetes can manage its lifecycle. It must not include AWS
credentials, tokens, local environment files, or development-only artifacts.
Select and scan the exact base image when the Dockerfile is implemented.

## Project layout

- `app/` - Python HTTP service and tests
- `chart/` - Helm chart, to be added in Phase 2
- `infra/` - Terraform, to be added after the provisioning gates
- `.github/workflows/` - PR checks and controlled release workflows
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
- Terraform apply and destroy are manual and approval-gated.
- The configured USD 40/month budget sends alerts; it does not cap spend or
  automatically stop resources.
- The EKS standard-support control-plane fee alone is approximately USD 73 for
  730 hours of continuous operation, before worker and networking charges.
  Keep the lab ephemeral.
