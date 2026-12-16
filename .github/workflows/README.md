# GitHub Actions workflows

`pull-request-checks.yml` validates source changes on pull requests to `main`
and during manual dispatch. It runs Python HTTP integration tests, builds the
container image with Docker Buildx, lints/renders the Helm chart, and checks
Terraform formatting and validation.

The workflow has `contents: read` permission only. It does not configure AWS
credentials, assume an OIDC role, access AWS, push an image, deploy Helm, or
run Terraform apply/destroy.

Workflow artifacts contain only rendered Kubernetes manifests. Docker build
output is local to the hosted runner and is discarded after the job.

`publish-image.yml` publishes only from `main` or a manual run on `main`, using
the commit SHA as an immutable tag and the `eks-publish` GitHub environment.
It assumes the `eks-platform-lab-image-publish` role and verifies the pushed
image before reporting success.

`deploy-lab.yml` is manual-only and requires the `eks-lab` GitHub environment.
It accepts an immutable image tag, assumes the separate
`eks-platform-lab-cluster-deploy` role, verifies ECR, updates kubeconfig,
deploys the Helm chart with `--rollback-on-failure`, waits for rollout, and
verifies pod readiness.
The job runs on the ephemeral AWS CodeBuild runner in the VPC so it can reach
the restricted EKS API through private networking. For a new environment, the
runner project must be enabled in Terraform after its GitHub CodeConnections
app is authorized.
The `eks-platform-demo` namespace is pre-created with the cluster-admin
identity; the deploy role and Helm release do not create or manage it.

For a new environment, before enabling privileged workflows, confirm the
required pull-request checks pass. Restrict both environments to `main` and
decide whether environment approvals are required.
The user chose zero required PR approvals and no
external reviewer; this is a deviation from the original review policy.
Terraform apply/destroy remains outside these workflows.

Current status: the workflows are merged to protected `main`. PR #2 merged the
OIDC subject correction after all four required checks passed. The publisher
workflow was then manually run from `main` (run #6) and published image tag
`7079cd252535f34c10ac17d6ab11bd7767835df0` with digest
`sha256:7f91e2039cb316e9ed7d481f682143b765a438b9bede98b7e5bf31fb26cffbdc`.
The manual deployment (run #1) succeeded on the VPC-connected CodeBuild runner:
Helm release `phase2` is `deployed` in `eks-platform-demo`, and its pod is
`1/1 Running`. The EKS public API remains restricted to the approved `/32`.
A controlled rollback test on an isolated temporary release also succeeded;
the failed upgrade rolled back automatically and `phase2` remained unchanged.
Both environments allow only `main` and have no required reviewers, per user
choice. The `main` branch requires PRs with zero approvals, no bypass, and the
four PR workflow checks. The publisher's push trigger is limited to app and
container-build inputs; manual dispatch remains available.
