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

`terraform-lab.yml` is manual-only, restricted to protected `main`, and uses
the `eks-infra` environment plus the infrastructure role's GitHub OIDC trust.
It initializes the remote S3 state, creates a fresh plan on the runner, and
applies only when the plan contains exactly the encrypted launch-template
creation and managed node-group replacement. It does not upload the plan or
JSON output. It then verifies the replacement node group and encrypted EBS
volumes, and removes temporary plan files. Any other Terraform change stops
the job before apply.

Set these variables on the `eks-infra` environment before dispatching:

- `EKS_ENDPOINT_PUBLIC_ACCESS_CIDRS`: JSON array containing the currently
  approved operator IPv4 CIDR(s), for example `["49.206.19.153/32"]`.
- `TF_VAR_ENABLE_DEPLOY_RUNNER`: `true` to preserve the current CodeBuild
  runner, or `false` only if intentionally changing it.
- `TF_VAR_ENABLE_DEPLOY_RUNNER_WEBHOOK`: preserve the current configured
  webhook value.
- `TF_VAR_DEPLOY_RUNNER_CONNECTION_ARN`: the authorized GitHub connection ARN
  currently used by the CodeBuild runner.

The infrastructure role must have the temporary, plan-specific permissions
required to read the Terraform state and apply only the guarded changes. Remove
those permissions after the workflow succeeds; do not put their ARN in
Terraform's `infrastructure_managed_policy_arns` variable.
