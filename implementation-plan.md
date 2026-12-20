# AWS Kubernetes Platform: Production-Ready EKS Platform

## Phase-wise Implementation Plan

## Project outcome

Build a reusable, cost-conscious EKS learning platform that can deploy a small
stateless sample service through a secure GitHub Actions workflow. The platform
will demonstrate infrastructure as code, workload security, health checks,
monitoring, rollback, recovery, and teardown.

The first release is a nonproduction learning lab. It must not be described as
production-ready until its availability, capacity, security, recovery, and
operational requirements have been independently defined and validated.

## Current baseline

The earlier live-resource statements in this baseline are historical. The lab
was rebuilt and subsequently destroyed on 2026-12-21, including its state
bucket; see Phase 8 for current evidence.

- Phase 0-5 implementation was merged through PR #1. PR #2 corrected the
  GitHub OIDC subject mismatch and merged as
  `7079cd252535f34c10ac17d6ab11bd7767835df0`.
- Python 3.12.10 was installed with the user's approval. The sample app uses
  only the standard library; its four HTTP integration tests pass.
- The GitHub repository is public. `main` requires PRs with zero
  approvals, disallows bypass/force-push/deletion, and requires all four PR
  workflow checks. All four required checks passed on PR #2. Both
  `eks-publish` and `eks-lab` are restricted to `main` with no reviewers.
- AWS CLI profile `eks-project` uses IAM Identity Center SSO. Its assigned
  AdministratorAccess permissions are broad; verify account isolation before
  provisioning and use narrower roles for routine automation.
- The user confirmed the dedicated sandbox account. The active `eks-project`
  SSO identity was verified in that account. Its workload region is
  `eu-north-1`; do not assume the CLI default `us-east-1`.
- Docker Desktop is unavailable, but local Docker is optional. Use
  GitHub-hosted runners for container builds; Docker/WSL setup must not block
  project implementation.
- The cost preference is to minimize spend and run the lab only for planned
  exercises. AWS budgets notify but do not stop resources.
- Phase 0 choices: USD 40/month alert, Python app, accepted two-AZ/private-node/
  one-NAT/no-public-load-balancer lab topology, and the repository
  `https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform`
  (public; `main` is published and requires PRs).
- GitHub/AWS policy selected: protect `main`, keep PR workflows
  credential-free, use narrowly scoped OIDC, manually trigger Terraform
  apply/destroy, publish images after merge, and manually trigger lab
  deployments. The user chose zero required PR approvals and no external
  reviewer; record this as a deliberate deviation from the original PR-review
  policy. The `main` PR rule, required checks, and main-only environments are
  configured.
- AWS Budget `eks-platform-lab-monthly-cost` was configured in the Budgets API
  region `us-east-1`: USD 40/month, actual alerts at 50%, 80%, and 100%, and a
  100% forecast alert. AWS reports one email subscriber for each threshold;
  its API does not expose email-confirmation status. The user confirmed
  completing the budget verification email on 2026-12-16. Do not trigger
  spending just to test an alert threshold. The budget was deleted with owner
  approval after the final teardown.
- AWS's [published EKS pricing](https://aws.amazon.com/eks/pricing/) lists a
  standard-support fee of USD 0.10 per cluster-hour (approximately USD 73 for
  730 hours, checked 2026-12-16), before other charges. AWS Price List values
  for `eu-north-1` on 2026-12-16 are USD 0.0216/hour for Linux `t3.small`,
  USD 0.046/hour for NAT Gateway, USD 0.005/hour for its in-use public IPv4,
  and USD 0.0836/GiB-month for gp3. The former node root volume was 20 GiB.
  A script-based estimate is about USD 0.70 for four hours and USD 127.67 for
  730 hours with one cluster, one node, one NAT Gateway, one public IPv4, and
  20 GiB gp3. NAT data processing, internet/cross-AZ transfer, CodeBuild time,
  ECR, S3 state versions, and CloudWatch logs are excluded. The account-plan
  API returned no credit record; use the no-credit assumption.

Phase 0 status: **Pass**. Account, region, USD 40 alert budget, app, topology,
and no-credit assumption are recorded. The cost estimate is documented, and
the user confirmed completing the budget verification email on 2026-12-16.
The user selected zero PR approvals. The environments are main-only with no
reviewers, as selected by the user. The Budgets API does not expose email
confirmation status.

Phase 1 status: the Python service, HTTP tests, `.gitignore`, README, and phase
directory structure are implemented. The tests and live endpoint smoke test
pass. The initial scaffold commit is published to `main`; hosted app tests and
container build also pass, and the workload is live in the EKS lab.

Phase 2 status: the container definition, Helm chart, and credential-free
pull-request workflow are merged to `main`. All four hosted checks passed on
PR #2.

Phase 3 implementation status: the state bucket, VPC, EKS, ECR, and OIDC roles
are live. Terraform format and validation pass, and the cluster endpoint remains
restricted. The infrastructure role has no attached permissions. A generated
Autopilot baseline was not attached because it includes wildcard-resource and
destructive IAM actions; do not use it as-is. The image-publish and
namespace-scoped deploy roles use exact ID-qualified OIDC subjects. `main`
requires PRs and all four PR checks; both deployment environments are main-only
with no reviewers by user choice.

## Phase 0 - Confirm prerequisites and approve a cost envelope

Tasks:
1. Confirm the AWS account is an isolated project sandbox; otherwise stop before
   creating resources and resolve account isolation.
2. Confirm the workload region, cost ceiling, available credits/Free Tier
   eligibility, and who receives budget alerts.
3. Confirm the GitHub repository, organization, and protected-branch or
   environment approach.
4. Choose the sample app language and verify GitHub-hosted runners can build
   its image. Do not make local Docker/WSL setup a prerequisite.
5. Estimate the lab's major charges before deployment: EKS control plane,
   worker EC2/EBS, NAT Gateway, public IPv4, ECR, logs/metrics, and state storage.
   Record the no-credit assumption; the USD 40 alert is not a spending cap.
6. Confirm the first lab topology: one region, two-AZ VPC, private worker nodes,
   one shared NAT Gateway as a documented lab tradeoff, restricted EKS API
   access, small bounded managed node group, and no public load balancer by
   default.

Deliverables:
- Recorded account, region, budget, repository, app-language, and CI decisions.
- Budget alert configured before any long-lived infrastructure is created.
- Updated architecture decisions and cost estimate.

Exit gate: account isolation, region, budget ceiling, repository, Free
Tier/credit status (or an explicit no-credit assumption), GitHub
branch/deployment policy, budget notification subscription (confirmed if
prompted), and a cost-reviewed ephemeral runtime are recorded. These Phase 0
decisions are complete; the actual branch/workflow controls and reviewed
Terraform plan remain prerequisites to AWS apply in later phases.

## Phase 1 - Create the repository and define the sample service

Tasks:
1. Create the initial repository layout on `main` with a clear structure for
   `app/`, `chart/`, `infra/`, `.github/workflows/`, and `docs/`.
2. Configure `main` to require pull requests and passing checks before merge;
   block direct pushes and keep AWS credentials out of pull-request workflows.
   Add required status checks after the Phase 2 CI workflow has run successfully.
3. Define a small stateless HTTP service and its behavior. Include `/healthz`
   for liveness and `/readyz` for readiness; document what each endpoint checks.
4. Define container requirements: minimal supported base image, non-root
   execution where practical, predictable startup, and no embedded credentials.
5. Define the Kubernetes namespace, service account, service port, and default
   resource request/limit values appropriate for a small demo.
6. Add `.gitignore` rules for Terraform state, plan files, kubeconfig, secrets,
   local build output, and generated artifacts.
7. Add a concise README with local development, tests, and current limitations.

Deliverables:
- Initial repository layout and app contract.
- Working sample service source and focused unit/HTTP tests.
- No AWS account secrets or generated state in source control.

Exit gate: the service starts, tests pass, and health/readiness semantics are
documented. The service remains stateless; persistent storage is out of scope
unless separately approved.

## Phase 2 - Package the app and add pull-request validation

Tasks:
1. Add a container build definition and verify the image can be built by a
   GitHub-hosted runner.
2. Create a Helm chart with Deployment, ClusterIP Service, namespace/service
   account settings, probes, resource requests/limits, and configurable image
   repository/tag.
3. Set safe pod defaults where supported: non-root user, dropped capabilities,
   seccomp `RuntimeDefault`, read-only root filesystem where compatible, and
   service-account token mounting disabled unless needed.
4. Add chart values for the lab without hardcoding account IDs, credentials,
   mutable `latest` tags, or environment-specific secrets.
5. Add pull-request GitHub Actions checks for app tests, container build,
   Terraform formatting/validation, and Helm lint/template rendering as each
   component is introduced.
6. Keep these checks credential-free; they must not deploy or access AWS.

Deliverables:
- Reproducible app image build and Helm-rendered manifests.
- Pull-request checks with clear failure reporting.

Exit gate: a pull request passes app tests, image build, Terraform checks, and
Helm validation without AWS credentials.

## Phase 3 - Build the Terraform foundation and AWS identity model

Tasks:
1. Choose and document a Terraform module/state layout before provisioning.
2. Set up encrypted, versioned remote Terraform state and the locking approach
   supported by the selected Terraform version. Restrict state access; state
   may contain sensitive values.
3. Implement tagged network resources for a two-AZ VPC with public and private
   subnets. Keep worker nodes private; document the single-NAT lab's AZ and
   cross-AZ tradeoffs.
4. Implement an EKS Standard-mode control plane (default operating mode) and a
   small managed node group with explicit minimum, desired, and maximum sizes.
   Do not add a provisioned control-plane tier or node autoscaler by default.
5. Restrict cluster API access to the approved operator path/IP; never use an
   unrestricted `0.0.0.0/0` allow-list.
6. Define EKS access for named human roles and separate IAM roles for
   infrastructure provisioning, CI image publishing, and cluster deployment.
7. Configure GitHub OIDC trust restricted to the exact repository and approved
   branch/environment claims. Use short-lived credentials, not static AWS keys.
8. Add an ECR repository with immutable image tags, appropriate scan settings,
   and lifecycle rules to remove unneeded images.
9. Pin and validate currently supported EKS/Kubernetes and add-on versions at
   implementation time rather than relying on stale version assumptions.
10. Review the Terraform plan, resource exposure, and estimated charges before
    each apply. Keep apply/destroy manually triggered from protected `main`,
    approval-gated, and limited to an authorized infrastructure role.

Deliverables:
- Reviewed Terraform for state backend, VPC, EKS, ECR, and narrowly scoped IAM.
- Documented provisioning and teardown commands/procedures.
- No cloud resources applied until the plan and costs are explicitly reviewed.

Exit gate: Terraform formatting, validation, and plan review pass; remote state
and access controls are verified; the approved plan fits the cost ceiling.

## Phase 4 - Provision the lab and establish cluster access

Tasks:
1. Apply the reviewed Terraform configuration using the `eks-project` SSO
   profile and the confirmed workload region.
2. Verify VPC/subnet routes, private node placement, node group bounds, EKS
   endpoint restrictions, and resource tags.
3. Configure kubeconfig and verify access with the intended operator identity.
4. Verify cluster and core add-on health, node readiness, and that unauthorized
   identities cannot use the cluster.
5. Record actual resources and observed costs; do not broaden access to work
   around an authorization failure.

Deliverables:
- A working, bounded nonproduction EKS cluster and verified operator access.
- Provisioning evidence and any deviations from the reviewed plan.

Exit gate: cluster, nodes, network, and access checks succeed, and no
unintended public endpoint or worker exposure exists.

Phase 4 implementation status: the reviewed plan was applied in account
`237468938923`, region `eu-north-1`, on 2026-12-16. The cluster
`eks-platform-lab` is Active on Kubernetes `1.37`, with one Ready
`t3.small` node, private worker placement, CoreDNS, kube-proxy, and VPC CNI
Active, and an operator-restricted public API CIDR. The cluster used remote
S3 state and no resources outside the reviewed plan were added. Billing data
is still estimated/delayed; recheck Cost Explorer after teardown.

## Phase 5 - Build, publish, and deploy through GitHub Actions

Tasks:
1. Add a protected-branch workflow that builds and publishes the sample image
   after merge to `main` on a GitHub-hosted runner, tagging it with an immutable
   commit SHA or release version.
2. Authenticate to AWS using the scoped GitHub OIDC role and publish to ECR.
   Re-authenticate at the start of each build; never store long-lived AWS keys.
3. Verify the pushed image exists in ECR and record its digest/tag.
4. Add a manually triggered lab deployment workflow that uses a separate role,
   selects the intended EKS cluster/namespace, and deploys the chart with Helm.
5. Fail deployment if Helm rollout or readiness checks do not succeed.
6. Confirm GitHub trust conditions, role permissions, and repository/environment
   protections are restrictive and reviewed.

Deliverables:
- End-to-end source change -> PR checks -> immutable ECR image -> Helm release.
- Deployment logs identify the chart and image version/digest.

Exit gate: a reviewed change deploys successfully without static AWS
credentials, and an unauthorized branch/repository cannot assume deployment
permissions.

Phase 5 status: publisher run [#6](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/49860705346)
published immutable image
`7079cd252535f34c10ac17d6ab11bd7767835df0` with digest
`sha256:7f91e2039cb316e9ed7d481f682143b765a438b9bede98b7e5bf31fb26cffbdc`.
Deployment run [#1](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/49861097128)
used the VPC-connected CodeBuild runner and verified Helm release `phase2`,
the `eks-platform-demo` namespace, a successful rollout, and one `1/1 Running`
pod. The cluster API remains restricted to `49.206.19.153/32`. The
controlled `rollback-test` release failed an upgrade to a nonexistent image
tag and Helm restored the known-good revision; the active `phase2` release
remained unchanged and `1/1 Running`. The infrastructure role remains
unpermissioned; the generated Autopilot policy was not attached.

## Phase 6 - Harden the workload and exercise recovery

Tasks:
1. Verify liveness/readiness probes, non-root execution, resource requests and
   limits, namespace/service-account isolation, and secret handling.
2. Add a default-deny network policy and narrowly scoped allow rules only after
   verifying the selected EKS networking/CNI configuration enforces them.
3. Keep AWS permissions off pods by default. If a concrete app feature needs
   AWS access, add EKS Pod Identity for a dedicated service account and a
   resource-scoped role; test allowed and denied operations.
4. If needed, separately exercise active-release recovery in an approved
   maintenance window; Phase 5's failure-injection test used an isolated
   temporary release.
5. Document the app's stateless recovery model; do not claim backup/restore of
   application data when no persistent data exists.

Deliverables:
- Hardened Helm workload values/manifests and tested access boundaries.
- Rollback runbook and recorded rollback exercise.

Exit gate: the service runs with bounded resources and intended network/identity
permissions, and a failed release can be detected and rolled back.

## Phase 7 - Add observability, a dashboard, and actionable alerts

Tasks:
1. Begin with Kubernetes events, `kubectl` logs, application health endpoints,
   and resource metrics. Establish a baseline before installing a dashboard.
2. Select one dashboard/metrics path after estimating cost and node capacity.
   Preferred lab exercise: a lightweight, resource-bounded in-cluster
   Prometheus/Grafana stack with short retention, opened temporarily through
   `kubectl port-forward`. It is an operator dashboard, not part of the sample
   website. An AWS CloudWatch option is an alternative if its ingestion,
   retention, metrics, and query costs are accepted.
3. Create a dashboard for service availability, request/error behavior if
   instrumented, latency if measurable, and cluster/pod resource saturation.
4. Add actionable alerts for supported signals, with a runbook link and an
   explicitly chosen notification destination. Do not claim metrics that the
   app or selected stack does not collect.
5. Keep log volume and retention bounded. Add traces only if the sample has a
   meaningful request path and the cost/operational value is justified.
6. Test one representative alert and document dashboard access and cleanup.

Deliverables:
- Documented dashboard location/access method, metrics sources, alert rules,
  notification route, and retention.
- Dashboard and alert exercise with evidence of a test notification.

Exit gate: an operator can find service/cluster health, identify a simulated
problem, and follow the linked runbook without leaving monitoring resources
running unintentionally.

## Phase 8 - Document upgrades, recovery, and cost-safe teardown

Tasks:
1. Document the supported EKS upgrade sequence, add-on compatibility checks,
   maintenance window, validation, and recovery/rebuild approach. Exercise
   upgrades only in the disposable lab.
2. Document Terraform recovery and state-version recovery; explain that
   restoring Terraform state does not restore deleted infrastructure or data.
3. If persistent data is added later, define and test encrypted backups,
   retention, restore objectives, and cleanup before adding it. Persistent data
   and backups are not part of the initial stateless release.
4. Document start/stop or destroy choices, who may apply/destroy, and how to
   preserve state intentionally.
5. After destroy, inspect for remaining NAT gateways, load balancers, public
   IPv4 addresses, EC2/EBS volumes, snapshots, log groups, ECR images, S3
   versions, and backups; remove only resources approved for deletion.
6. Check billing after teardown because usage and billing data may be delayed.
7. Update the README, architecture, `edgecase.md`, and `eval.md` with setup,
   deploy, dashboard, operations, cost assumptions, known limitations, and
   completed/pending exercises.

Deliverables:
- Upgrade/rebuild/teardown runbooks and final cost review.
- Updated project docs with actual implementation status, not intended status.

Status: the [Phase 8 runbook](./docs/phase8-operations.md) records the approved
2026-12-21 teardown, regional inventory, retained state, and subsequent EKS
1.36 rebuild and subsequent 1.37 control-plane, node, and kube-proxy upgrade.
An isolated S3 state-version restore and Terraform inspection were verified.
The final teardown removed the lab, ECR images, state bucket and versions, and
the three project GitHub connections. Regional inventory was checked.
Delayed billing follow-up is pending starting 2026-12-22, so the exit gate
remains open.

Exit gate: the lab can be safely torn down and leftover charges/resources are
understood; the docs let another developer reproduce and operate the exercise.

## Phase 9 - Optional production-readiness assessment

This phase is a design and validation gate, not an automatic expansion of the
learning lab. Before any production use, assess and document:

- Availability targets, multi-AZ capacity, ingress/TLS/DNS, and failure modes.
- Least-privilege access, account boundaries, audit controls, and security
  review.
- Capacity, scaling, upgrade, patching, and on-call ownership.
- Durable backups, restore tests, RPO/RTO, data sensitivity, and regional
  recovery requirements.
- SLO-based observability, alert routing, retention, and incident runbooks.
- Cost allocation, production budgets, and approval/change controls.

Exit gate: production adoption is explicitly approved against real workload,
security, compliance, recovery, staffing, and budget requirements. Completing
the lab alone does not satisfy this gate.

## Dependencies and implementation order

- Phase 0 blocks all AWS provisioning.
- Phase 1 defines the service used by Phases 2, 5, and 6.
- Phase 2 can proceed without AWS credentials; Phase 3 enables AWS resources
  and scoped CI identities.
- Phase 4 depends on an approved and applied Phase 3 plan.
- Phase 5 depends on a working cluster, ECR, and OIDC roles from Phases 3-4.
- Phase 6 depends on a deployed service.
- Phase 7 depends on a working cluster and service; do not install observability
  components before confirming their resource and cost impact.
- Phase 8 follows the exercises and must be performed whenever the lab is no
  longer needed.
- Phase 9 is separate from the learning-lab acceptance criteria.

## Immediate next actions

1. Recheck billing after delayed usage is reported, starting on 2026-12-22.
   A budget alert is not a spending cap.
2. The state bucket and project GitHub connections were deleted during the
   final teardown. Bootstrap and authorize new connections before any rebuild.
3. Before further infrastructure changes, review cost and a narrowly scoped
   infrastructure policy. Do not attach the generated Autopilot baseline.
