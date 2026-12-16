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
deploys the Helm chart, waits for rollout, and verifies pod readiness.
The job runs on the ephemeral AWS CodeBuild runner in the VPC so it can reach
the restricted EKS API through private networking. The runner project must be
enabled in Terraform after its GitHub CodeConnections app is authorized.
The `eks-platform-demo` namespace is pre-created with the cluster-admin
identity; the deploy role and Helm release do not create or manage it.

Before enabling privileged workflows, confirm the required pull-request checks
pass. Restrict both environments to `main` and decide whether environment
approvals are required.
The user chose zero required PR approvals and no
external reviewer; this is a deviation from the original review policy.
Terraform apply/destroy remains outside these workflows.

Current status: these workflows are published on `phase0-5-completion`; PR #1
is open and all four checks passed on its implementation commit. The
documentation update will trigger a fresh check run. The `eks-publish` and `eks-lab`
environments do not exist. `main` requires PRs with zero approvals, no bypass,
and the four PR workflow checks. The publish and deploy jobs have job-level
guards for the expected repository and `main`, before AWS credentials are
requested. Verify the checks pass and configure environment policy before
image publication or deployment.
