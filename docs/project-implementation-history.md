# Project Implementation History

## 1. Purpose

This document explains how the AWS Kubernetes learning platform was built,
from initial requirements through Phase 7. It records the implementation
sequence, selected technologies, alternatives considered, live AWS state,
failures encountered, and the reasons decisions were made.

The implementation is a **cost-conscious nonproduction learning lab**, not a
claim of production certification. It demonstrates secure infrastructure,
container delivery, Kubernetes operations, workload isolation, observability,
rollback, and operational cleanup.

## 2. Starting point

The project began with several constraints:

- A dedicated AWS sandbox account, not a shared corporate account.
- One workload region: `eu-north-1`.
- GitHub-hosted CI/CD where practical.
- No long-lived AWS access keys in GitHub.
- A small, stateless sample application.
- A low-cost learning topology.
- Explicit protection of `main`.
- Manual infrastructure apply/destroy.
- A USD 40/month budget alert as an envelope, not a spending cap.

The initial AWS account was verified as `237468938923`. Terraform, AWS CLI,
GitHub Actions, Helm, Python, and Kubernetes were then used to build the
platform in phases.

## 3. Technology decisions

### 3.1 Amazon EKS

Amazon EKS was selected instead of self-managing Kubernetes control-plane
components on EC2.

Reasons:

- The AWS-managed control plane removes etcd, control-plane upgrade, and
  control-plane HA operations from the personal learning lab.
- It provides direct practice with AWS IAM, managed node groups, add-ons,
  Kubernetes access entries, and OIDC.
- It is close to the production AWS operating model while remaining disposable.

Tradeoffs:

- The EKS control plane is not free and remains billable by the hour.
- The baseline node topology does not provide production-level node fault
  tolerance.
- It is less portable than a fully self-managed Kubernetes distribution.

### 3.2 Terraform

Terraform was selected for infrastructure provisioning.

Reasons:

- It expresses VPC, EKS, ECR, IAM, and supporting resources as reviewable code.
- Plans expose creates, changes, replacements, and deletes before apply.
- Remote state and native state locking provide repeatable operations.
- The design separates bootstrap resources from the main lab environment.

Alternatives considered:

- AWS CloudFormation was not chosen because the project also needed modules,
  local review workflows, and a portable command-line operator experience.
- CDK was not chosen because it would add an application-language abstraction
  above CloudFormation and was unnecessary for this infrastructure size.
- Manual AWS Console creation was rejected because it would not provide a
  reproducible or reviewable implementation.

### 3.3 S3 remote state

The state backend uses an S3 bucket in the workload region with:

- AES256 encryption.
- Versioning.
- Public access blocked.
- Terraform native S3 state locking.

Reasons:

- State is shared and persistent without storing state in Git.
- Versioning supports state rollback investigations.
- Locking prevents concurrent state mutation.
- It is small and inexpensive for this lab.

State is not treated as a backup of infrastructure or application data.
Terraform state recovery does not recreate deleted AWS resources.

### 3.4 Python

Python was selected for the sample workload.

Reasons:

- It is small and readable.
- The standard library is sufficient for a stateless HTTP server.
- Docker image build time remains low.
- Unit and HTTP integration tests require no third-party runtime dependency.

The app exposes:

- `/` for basic service status.
- `/healthz` for liveness.
- `/readyz` for readiness.
- JSON `404` responses for unknown routes.

It is deliberately stateless and makes no AWS API calls.

### 3.5 Docker and Helm

The application uses Docker for the container image and Helm for Kubernetes
delivery.

Reasons for Docker:

- It produces a consistent runtime artifact.
- The image can run without local Docker/WSL by using GitHub-hosted Buildx.
- Immutable image tags provide a direct link from source commit to deployment.

Reasons for Helm:

- It separates application templates from environment values.
- It supports repeatable upgrades and rollback history.
- It makes probes, resources, service account settings, security contexts,
  namespace behavior, and image references explicit.

The chart is deployed to `eks-platform-demo` as the `phase2` Helm release.

### 3.6 GitHub Actions and OIDC

GitHub Actions was selected for CI/CD.

Reasons:

- Pull-request checks run without local credentials.
- Hosted runners remove the need for local Docker setup.
- GitHub OIDC allows short-lived AWS role sessions.
- Protected environments and `main` can govern publishing and deployment.
- No static AWS access keys are stored in GitHub secrets.

Roles were separated into:

- Infrastructure provisioning.
- ECR image publishing.
- Kubernetes namespace deployment.

The infrastructure, image, and deploy role trusts use exact repository,
owner/repository ID, and environment-qualified GitHub OIDC subjects.

### 3.7 Amazon ECR

Amazon ECR was selected instead of Docker Hub or another public registry.

Reasons:

- It keeps the image in the project AWS account.
- It integrates with EKS and IAM.
- It supports immutable tags and scan-on-push.
- It allows the deploy role to inspect only the required repository.

The image is tagged with the immutable commit SHA, not `latest`.

### 3.8 AWS CodeBuild deployment runner

The deployment workflow runs on a VPC-connected CodeBuild runner.

Reasons:

- It can reach the private/network-restricted EKS API path.
- It keeps deployment credentials in an OIDC-scoped GitHub workflow.
- It avoids a public load balancer or public ingress for the sample app.

The cluster deployment role has namespace-scoped Kubernetes edit access for
`eks-platform-demo`, not unrestricted cluster administration.

### 3.9 Network and cost design

The initial network uses:

- Two Availability Zones.
- Public and private subnets.
- One shared NAT Gateway.
- Private worker nodes.
- A restricted public EKS API allow-list.
- No public application load balancer.

The one-NAT design was selected because it is cost-reduced for a temporary
learning lab. It has an Availability Zone and cross-AZ dependency. The
production alternative is one NAT Gateway per AZ or an explicit VPC endpoint
strategy.

The node group starts at one `t3.small` node with
`min=1`, `desired=1`, and `max=2`.

The replacement Phase 3 exercise added an encrypted 20 GiB gp3 launch template
and replaced the old node group, preserving the approved size bounds.

### 3.10 Root volume encryption

The original node root volume was unencrypted. The implementation later used
an encrypted launch template and a replacement managed node group.

Reasons:

- EC2 root EBS encryption is an important baseline security control.
- The managed node group replacement uses a custom launch template.
- The old node group is deleted only after the replacement becomes active.

The live replacement node group is `eks-platform-lab-nodes-encrypted`.

### 3.11 VPC CNI network policy

VPC CNI network policy enforcement was enabled in the cluster add-on.

Live configuration:

- `"enableNetworkPolicy": "true"` on the `vpc-cni` add-on.
- The `aws-eks-nodeagent` runs with
  `--enable-network-policy=true`.

The chart uses:

- A default-deny ingress and egress policy.
- Same-namespace ingress on TCP port `8080`.
- DNS egress to CoreDNS in `kube-system`.

This was verified by:

- Successful same-namespace service traffic.
- Cross-namespace traffic timing out.
- External TCP egress from the sample pod being denied.

NetworkPolicy objects alone were not considered proof. The live node-agent
argument and the enforcement tests provided the evidence.

### 3.12 Pod Security

The chart sets:

- `runAsNonRoot`.
- A fixed non-root UID/GID.
- `seccompProfile: RuntimeDefault`.
- No privilege escalation.
- Dropped Linux capabilities.
- A read-only root filesystem.
- Service-account token mounting disabled.

The `eks-platform-demo` namespace was labeled with restricted Pod Security
Admission. The namespace label is administrator-managed because the
namespace-scoped deploy role intentionally has no cluster namespace patch
permission.

### 3.13 Metrics and observability

Phase 7 used temporary in-cluster Prometheus, Alertmanager, kube-state-metrics,
and Grafana.

Reasons:

- It avoids AWS ingestion and managed metrics charges.
- It provides an understandable learning exercise for Prometheus, Grafana,
  Alertmanager, Kubernetes discovery, and dashboard design.
- The stack is bounded and removed after evidence is captured.
- It requires no public dashboard endpoint.

Constraints:

- Prometheus retention is six hours.
- Storage is emptyDir and not persistent.
- Grafana storage is not persistent.
- Access is through `kubectl port-forward`.

The dashboard displays:

- Ready sample pods.
- Container CPU usage.
- Working-set memory.
- Container restart count.

Alert delivery was verified through a unique Alertmanager webhook payload
recorded by the temporary webhook pod.

Metrics Server was installed for live node and pod CPU/memory metrics.

## 4. Implementation sequence

### Phase 0: Prerequisites and cost envelope

Phase 0 established:

- A dedicated sandbox account.
- Region `eu-north-1`.
- IAM Identity Center profile `eks-project`.
- A USD 40 monthly budget alert.
- A cost-conscious topology.
- A stateless Python sample.
- Protected `main` and GitHub environments.

The budget does not cap or stop AWS spend.

### Phase 1: Repository and sample service

Phase 1 created:

- The repository structure.
- The Python HTTP service.
- `/healthz` and `/readyz`.
- Four focused HTTP/unit tests.
- Terraform, state, kubeconfig, and secret ignore rules.

The application was verified locally and the health/readiness behavior was
documented.

### Phase 2: Container, Helm, and PR checks

Phase 2 added:

- A container image build.
- Helm templates for Deployment, Service, namespace, and service account.
- Pod security defaults.
- Resource requests and limits.
- Liveness, readiness, and startup probes.
- A credential-free PR validation workflow.

The PR workflow validates:

- Python tests.
- Container build.
- Helm lint and render.
- Terraform formatting and validation.

All app delivery credentials are absent from PR workflows.

### Phase 3: Terraform foundation and identity

Phase 3 created the infrastructure foundation:

- S3 remote state and locking.
- VPC and private/public subnets.
- EKS control plane.
- Managed node group.
- ECR repository.
- GitHub OIDC provider.
- Infrastructure, image-publish, and deploy roles.
- Exact OIDC trust subjects.
- Restricted EKS public endpoint.

An initial infrastructure policy candidate generated by a static analyzer was
not attached. It contained wildcard resources and IAM policy mutation actions.

A temporary inline infrastructure policy was later used for the exact
node-group replacement. It was not placed in
`infrastructure_managed_policy_arns` and was removed after apply.

The encrypted node replacement:

1. Created launch template
   `eks-platform-lab-nodes-encrypted-*`.
2. Created replacement node group
   `eks-platform-lab-nodes-encrypted`.
3. Kept the old node group until the replacement was active.
4. Deleted the old node group.
5. Verified the replacement root volume was encrypted.

The Terraform workflow was added through protected `main` with a fresh plan
and an exact-change guard.

### Phase 4: Provisioning and cluster access

Phase 4 applied the reviewed infrastructure plan and verified:

- Private worker placement.
- Bounded `1/1/2` node capacity.
- Restricted public API CIDR.
- EKS and add-on health.
- The intended SSO administrator access entry.
- Denial of an identity without an access entry.
- ECR immutability and scan settings.

The cluster operated as `eks-platform-lab` in `eu-north-1` on Kubernetes
`1.37`.

### Phase 5: Build, publish, and deploy

Phase 5 implemented:

- Immutable image publishing to ECR.
- OIDC image-publisher credentials.
- Separate OIDC cluster-deployment credentials.
- A VPC-connected CodeBuild runner.
- Helm deployment with `--wait` and rollback-on-failure.
- Rollout verification.
- A controlled rollback exercise.

The known-good image was published as:

- Tag: `7079cd252535f34c10ac17d6ab11bd7767835df0`.
- Digest:
  `sha256:7f91e2039cb316e9ed7d481f682143b765a438b9bede98b7e5bf31fb26cffbdc`.

The active Helm release is `phase2` in `eks-platform-demo`.

### Phase 6: Workload hardening

Phase 6 added:

- Restricted namespace Pod Security labels.
- Default-deny network policies.
- Same-namespace HTTP ingress.
- DNS-only egress for the sample path.
- External and cross-namespace egress denial.
- Live pod security verification.

The app remains without AWS permissions and Pod Identity is not applicable.

The rollback behavior was tested earlier and remained in the active release
without interrupting the known-good pod.

### Phase 7: Observability

Phase 7 added a temporary observability exercise:

- Metrics Server.
- Prometheus.
- kube-state-metrics.
- Alertmanager.
- Grafana.
- A temporary webhook receiver.
- A sample dashboard.
- A unique webhook alert test.
- Six-hour metrics/alert retention intent.
- No persistent observability storage.

The stack was tested with live node and pod metrics, then removed.

The node group was temporarily scaled from one to two nodes for Pod
placement and restored to one node after cleanup.

## 5. Live platform state

The live baseline is:

- Account: `237468938923`.
- Region: `eu-north-1`.
- Cluster: `eks-platform-lab`.
- Kubernetes: `1.37`.
- Node group:
  `eks-platform-lab-nodes-encrypted`.
- Desired node capacity: one.
- Root volume: encrypted gp3.
- Public EKS API CIDR:
  `49.206.19.153/32`.
- Namespace: `eks-platform-demo`.
- Helm release: `phase2`.
- Pod: `1/1 Running`.
- VPC CNI network policy enforcement enabled.
- Phase 7 observability stack removed after exercise.

The cluster, node, NAT Gateway, EBS, and state storage remain live and can
continue to incur charges.

## 6. CI/CD and review process

Protected `main`:

- Requires pull requests.
- Allows zero approvals by project choice.
- Has no bypass/force-push/deletion path.
- Requires four PR checks.
- Restricts privileged environments to `main`.

PR checks do not receive AWS credentials.

AWS deployment workflows use OIDC and exact environment claims. Terraform
infrastructure provisioning remains separate from image publishing and Helm
deployment.

## 7. Security decisions and tradeoffs

The design uses separation of duties:

- Human SSO for approved administration.
- Separate image-publisher role.
- Separate namespace deploy role.
- Separate infrastructure role.
- No AWS permissions in the sample pod.
- No static AWS keys in GitHub.

The infrastructure role remains unpermissioned outside an approved temporary
exercise.

The project selected:

- Exact resource ARNs over wildcard resources.
- Exact OIDC subjects over reusable organization-wide subjects.
- Inline temporary infrastructure permissions over an oversized managed policy
  for the node replacement.
- Namespace-scoped deployment over cluster-wide deploy rights.

## 8. Cost decisions

The project uses:

- One small managed node.
- One NAT Gateway.
- One private worker topology.
- No public application load balancer.
- No persistent observability stack.
- Ephemeral Metrics Server and monitoring exercise.
- Short lifecycle for test resources.

AWS charges that remain while the lab is live include:

- EKS control-plane time.
- EC2 and EBS.
- NAT Gateway time and data processing.
- Public IPv4 addressing.
- ECR storage.
- S3 state storage and versions.
- CodeBuild and log usage.

The environment should be destroyed when not in use. This is a planned Phase
8 follow-on.

## 9. Why these decisions fit the project

The implementation deliberately favors:

- Secure defaults over convenience.
- Reviewable plans over blind apply.
- Separate roles over one administrator role.
- Internal ClusterIP over public ingress.
- Ephemeral observability over always-on managed observability.
- Plain Python over framework overhead for a four-endpoint sample.
- Helm over raw Kubernetes YAML because repeatable upgrade/rollback is important.
- Terraform over manual Console operations for the infrastructure lifecycle.
- OIDC over static deployment secrets.
- Small bounded infrastructure over autoscaling complexity before it is needed.

## 10. Known limitations

- The project is a learning lab, not production certified.
- The node topology is one node and does not demonstrate node-level HA.
- The one-NAT design adds AZ/cross-AZ dependency.
- The API endpoint public entry point has an approved CIDR allow-list.
- The infrastructure role is unpermissioned outside approved temporary work.
- Persistent application data is out of scope.
- Metrics, logs, alerts, and backups do not meet production SLO requirements
  until separate operational targets are defined.
- Cost data can be delayed and the budget is only an alert mechanism.

## 11. Current completion

Completed:

- Phase 0: prerequisites and cost envelope.
- Phase 1: repository and sample service.
- Phase 2: container, Helm, and PR validation.
- Phase 3: Terraform foundation and identity model.
- Phase 4: cluster provisioning and access.
- Phase 5: image publishing and Helm deployment.
- Phase 6: workload hardening and network isolation.
- Phase 7: temporary observability and alert delivery.

Remaining:

- Phase 8: teardown, state/infrastructure recovery documentation, and
  leftover-resource/billing verification.
- Phase 9: optional production-readiness assessment.
