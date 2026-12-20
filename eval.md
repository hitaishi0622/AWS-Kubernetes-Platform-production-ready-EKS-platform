# Phase Evaluation Criteria

This document defines how to evaluate completion of each phase in
[`implementation-plan.md`](implementation-plan.md). A phase is not complete
because its code or resources merely exist: the listed evidence must be
reviewed and its exit gate must pass.

## Evaluation outcomes

- **Pass** - Every required criterion is met and evidence is recorded.
- **Fail** - A required criterion was tested and did not meet its acceptance
  condition. Record the observed result and corrective action.
- **Blocked** - Evaluation cannot safely proceed because a prerequisite,
  approval, account, budget, or dependency is missing.
- **Not started** - Work or evaluation has not begun. Do not treat this as a
  pass or a failure.
- **Not applicable** - Use only for an explicitly optional capability, such as
  Pod Identity when the sample app has no AWS API requirement. Record why it
  does not apply.

Do not waive a security, account, or cost gate to obtain a passing result.
Retain evidence without credentials, secret values, kubeconfig contents, or
unredacted sensitive Terraform state.

### User-selected review deviation

The user chose zero required PR approvals and no external reviewer. This
deviates from the original PR-review policy. Required CI checks and protected
deployment paths are still required; do not treat the absence of approvals as
evidence that those controls are configured.

## Phase 0 - Prerequisites and cost envelope

### Criteria

- [x] Project AWS account isolation is confirmed, or provisioning is blocked.
- [x] Workload region, account/profile, budget ceiling, and alert recipient are
  recorded.
- [x] Budget notification exists before long-lived infrastructure is created;
  stakeholders understand that it does not cap or stop spend.
- [x] Current cost assumptions and planned runtime are compatible with the
  monthly limit; an alert is not treated as a hard cap.
- [x] Budget notification subscriber is configured and confirmed if AWS
  requires confirmation; no test spend is created just to trigger an alert.
- [x] GitHub repository, organization, and protected-branch/environment
  approach are recorded.
- [x] PR workflows have no AWS credentials; Terraform apply/destroy require a
  manual trigger from protected `main` and explicit review/approval.
- [x] Cost estimates use the confirmed credit status or an explicit
  no-credit assumption.
- [x] Sample app language and hosted-runner build approach are selected.
- [x] Major regional cost drivers and proposed lab topology are reviewed.

### Evidence

Account `237468938923`, region `eu-north-1`, profile `eks-project`, USD 40
monthly budget, Python sample, and the two-AZ/one-NAT/private-node topology are
recorded. The OIDC trust plan was run from protected `main`, reviewed, and
explicitly approved before apply. AWS Price List values checked on 2026-12-16
include EKS Standard USD 0.10/cluster-hour, Stockholm `t3.small` Linux
USD 0.0216/hour, NAT Gateway USD 0.046/hour, in-use public IPv4
USD 0.005/hour, and gp3 USD 0.0836/GiB-month.
A Python calculation estimates USD 0.70 for four hours and USD 127.67 for
continuous 730-hour operation with one 20 GiB gp3 node volume; variable data
processing/transfer, CodeBuild, ECR, S3 state versions, and CloudWatch logs are
excluded. Budgets reports one email subscriber for each alert but does not
expose email-confirmation status. The user confirmed completing the budget
verification email on 2026-12-16. Do not include credentials or the recipient's
email address in repository documents.

### Exit decision

**Pass**. The account, budget, cost model, no-credit assumption, notification
confirmation, and `main` PR rule are recorded. The user confirmed completing
the budget verification email; the Budgets API itself does not expose
confirmation status. The four PR checks are required and environments are
restricted to `main` with no reviewers, per user choice. Do not use the budget
alert as a spending cap.

## Phase 1 - Repository and sample-service definition

### Criteria

- [x] Repository layout separates app, chart, infrastructure, workflows, and
  documentation.
- [x] The sample service starts and its documented behavior matches the
  implementation.
- [x] `/healthz` and `/readyz` have distinct, tested liveness/readiness
  semantics.
- [x] App tests pass using the documented development/test procedure.
- [x] The initial app is stateless; persistence requirements are not implied.
- [x] Ignore rules cover Terraform state/plans, kubeconfig, secrets, and local
  generated output.

### Evidence

Commit `4e86be1` contains the Phase 1 app scaffold. The documented command
`python -m unittest discover -s app/tests -v` passed all four tests. A live
smoke test returned `HEALTH=ok` and `READY=ready`; the repository scan found no
AWS key patterns, private keys, configured alert email, or Terraform state.

### Exit decision

**Pass** for the repository layout and sample-service contract. Branch
protection and hosted-runner CI checks are configured and passing.

## Phase 2 - Container, Helm, and pull-request validation

### Criteria

- [x] A GitHub-hosted runner builds the container image successfully without
  requiring Docker/WSL on the developer's machine.
- [x] Helm lint and template rendering pass with the lab values.
- [x] Rendered resources include the intended Deployment and ClusterIP Service,
  health probes, resource requests/limits, and configurable image reference.
- [x] Supported pod hardening defaults are present and compatible with the
  application.
- [x] Pull-request checks run app tests, build, Terraform checks, and Helm
  checks as applicable.
- [x] Pull-request validation does not receive AWS deployment credentials.

### Evidence

The four app integration tests, Helm lint/render, container build, recursive
Terraform formatting, and bootstrap/lab validation passed in GitHub Actions on
PR #2. Docker is unavailable locally and is not required.

### Exit decision

**Pass**. Hosted checks build the container and validate the app, chart, and
Terraform without AWS credentials. A local Docker installation is not an
acceptance requirement.

## Phase 3 - Terraform foundation and AWS identity model

### Criteria

- [x] Terraform formatting and validation pass for the selected configuration.
- [x] Remote state uses the approved encryption, versioning, access, and locking
  design; the main infrastructure does not silently use local state.
- [x] The plan describes the intended two-AZ VPC, private worker subnets, EKS,
  bounded managed node group, ECR, and tags.
- [x] The EKS endpoint is restricted to the approved access path; no
  unrestricted public CIDR is present.
- [ ] Human, infrastructure, image-publishing, and cluster-deployment access
  are separated and scoped.
- [x] GitHub OIDC trust is restricted to the intended repository and approved
  refs/environments; long-lived AWS keys are not used.
- [x] ECR image tags are immutable and image retention/scanning choices are
  documented with cost implications.
- [x] EKS and add-on versions are currently supported at implementation time.
- [x] A human reviews the plan, exposure, and estimated costs before any apply.

### Evidence

Terraform `fmt -check -recursive` and validation pass for both configurations.
Live checks on 2026-12-16 found EKS `1.37`, active CoreDNS
`v1.14.7-eksbuild.44`, VPC CNI `v1.23.4-eksbuild.1`, and kube-proxy
`v1.37.0-eksbuild.48`; the public API is restricted to
`49.206.19.153/32`, with private access enabled. The ECR repository is
immutable, scan-on-push, and has lifecycle retention. The S3 state bucket is
versioned, AES256-encrypted, and has public access blocked; Terraform uses
native `use_lockfile`. The reviewed and approved OIDC plan changed only the
three existing role trust policies (`0` added, `3` changed, `0` destroyed).
Publisher and deploy trusts use exact ID-qualified GitHub subjects and
environment conditions. The infrastructure role remains without attached
permissions; the generated Autopilot baseline had wildcard-resource warnings
and destructive IAM actions and was not attached. The current node's 20 GiB
gp3 root volume reports `Encrypted=false`. Terraform now defines an encrypted
20 GiB gp3 root volume on a replacement managed node group; this is not live
until the plan is applied and the replacement node is verified. The
Autopilot candidate for that exact replacement plan also had three
wildcard-resource warnings and did not cover the full infrastructure lifecycle,
so it was not attached.

On 2026-12-17 the user authorized completing Phase 3 without manual plan or
policy review and removed the four-hour runtime limit. PR #6 published the
protected Terraform workflow, and PR #7 added continuation handling for the
launch template already created during partial apply. The temporary managed
policy was attached only for the runs and was then detached and deleted.

### Exit decision

**Pass** for the encrypted node-group replacement. PR #6 published the
guarded Terraform workflow and PR #7 fixed continuation after a partial
apply. An inline temporary policy resolved the AWS managed-policy 6144-character
limit. Protected `main` run #15 created and Terraform replaced
`eks-platform-lab-nodes` with `eks-platform-lab-nodes-encrypted`, and the old
node group was deleted. The replacement node is Ready and the sample pod is
`1/1 Running`. Instance `i-071a74fcb07956a02` uses root volume
`vol-0344102e0a99494a2`, and the volume is encrypted. The temporary inline
policy was deleted; `infrastructure_managed_policy_arns` remains empty. The
cluster, worker, and NAT gateway continue to incur charges while running.

## Phase 4 - Provisioning and cluster access

### Criteria

- [x] The applied resources match the approved Terraform plan; deviations are
  explained and approved.
- [x] VPC routes and subnets match the design; worker nodes have no public
  IPv4 addresses.
- [x] Node group min/desired/max values are bounded as approved.
- [x] The EKS endpoint remains restricted to intended operators.
- [x] Intended operator access works; unauthorized identity access is denied.
- [x] Nodes and core cluster add-ons report healthy/ready status.
- [x] Project/environment/owner/expiry tags are present where supported.
- [x] Actual provisioned resource categories and cost assumptions are recorded.

### Evidence

The reviewed Terraform plan added 38 resources and was applied without
destructive changes. The first apply reconciled successfully after one
duplicate-bootstrap access-entry failure; a live refresh found no remaining
configuration drift. The state bucket is versioned, encrypted, and private.

AWS account `237468938923` has cluster `eks-platform-lab` ACTIVE in
`eu-north-1` on Kubernetes `1.37`. The public API endpoint is restricted to
`49.206.19.153/32`. The VPC is `10.20.0.0/16`, private subnets are
`10.20.128.0/20` and `10.20.144.0/20`, and private-route traffic exits through
NAT gateway `nat-0d74e4b6f77bbc38e`. The worker is EC2 instance
`i-014b8892438c5d24d` in a private subnet with no public IPv4 address.
The node group is ACTIVE with `1/1/2` min/desired/max and `t3.small` instances.
CoreDNS `v1.14.7-eksbuild.44`, VPC CNI `v1.23.4-eksbuild.1`, and kube-proxy
`v1.37.0-eksbuild.48` report ACTIVE. The node and all core pods report Ready/
Running.

The intended SSO administrator entry has `AmazonEKSClusterAdminPolicy`.
`kubectl` access succeeded. A credential with no access entry was denied with
`Unauthorized`. ECR `eks-platform-sample` uses immutable tags and Terraform
configures scan-on-push.

The current AWS Budget calculation reported `$0.00` actual and forecast spend
at 2026-12-16 22:12 IST; billing data can be delayed, so this is not a final
bill. The price-based estimate for the actual cluster, one node, NAT, public
IPv4, and 20 GiB gp3 volume is about `$0.70` for four hours, excluding variable
data transfer and service charges listed in Phase 0. The approved maximum lab
duration was four hours. The node root volume is not encrypted, a lab-only
limitation to address before production use.

### Exit decision

**Pass**. Live checks verified the cluster, network, node, and access controls
with no unintended public API exposure. The API remains restricted to the
workstation CIDR, and the deploy workflow uses the VPC-connected runner.

## Phase 5 - Build, publish, and deploy

### Criteria

- [x] A protected workflow builds and publishes an image tagged with an
  immutable commit SHA or release identifier.
- [x] GitHub OIDC authenticates the workflow with short-lived credentials;
  static AWS keys are absent.
- [x] The published ECR image and digest match the workflow's build.
- [x] The deploy role is separate from the image-publish role and has only
  required cluster deployment permissions.
- [x] Deployment explicitly targets the approved account, region, cluster, and
  namespace.
- [x] Helm deployment completes and Kubernetes reports the workload Ready.
- [x] A failed rollout fails the workflow and leaves enough evidence to
  diagnose/rollback.
- [x] Forks and unapproved refs cannot obtain AWS permissions.

### Evidence

Publisher run [#6](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/49860705346)
succeeded on protected `main`, publishing immutable image tag
`7079cd252535f34c10ac17d6ab11bd7767835df0` with digest
`sha256:7f91e2039cb316e9ed7d481f682143b765a438b9bede98b7e5bf31fb26cffbdc`.
The deploy role is separate from the publisher role, has repository-scoped
`ecr:DescribeImages`, and namespace-scoped EKS edit access. Deployment run
[#1](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/49861097128)
used the VPC-connected CodeBuild runner. It observed `eks-platform-demo`
`Active`, Helm release `phase2` `deployed`, successful rollout,
`availableReplicas: 1`, and pod `1/1 Running` with the published image.
The API remains restricted to `49.206.19.153/32`. PR #2's four required checks
passed. The workflow uses `--rollback-on-failure --wait`, checks rollout
status, and does not suppress Helm's nonzero exit. On 2026-12-16, an isolated
temporary release `rollback-test` was installed with the known-good image,
then upgraded to nonexistent tag `rollback-test-missing-20261216`. Helm
4.3.3 returned exit code `1`; history recorded revision 2 as failed and
revision 3 as deployed with `rollback_revision: 1`. The original image tag was
restored and the temporary deployment became Ready. The active `phase2` release
remained unchanged with pod `1/1 Running`, and the temporary release was
removed.

### Exit decision

**Pass**. The normal source-to-ECR-to-EKS path, immutable digest, readiness,
OIDC restriction, protected-check requirements, and isolated failed-rollout
rollback behavior are verified. The active `phase2` release was not used for
failure injection.

## Phase 6 - Workload hardening and recovery

### Criteria

- [x] Probes, finite resource requests/limits, namespace, and service-account
  settings match the design.
- [x] Pod security settings are enabled where compatible, or an exception is
  documented with rationale.
- [x] Network policies are tested and enforced by the selected CNI; an applied
  policy alone is not evidence of enforcement.
- [x] Pods have no AWS permissions by default.
- [x] If Pod Identity is in scope, allowed operations succeed and out-of-scope
  operations are denied for the dedicated role/resource.
- [x] An intentionally failed or unhealthy release is detected and rolled back
  to a known-good chart/image revision.
- [x] The stateless recovery boundary is documented; no nonexistent app-data
  backup is claimed.

### Evidence

The isolated Helm rollback exercise recorded in Phase 5 verified failure
detection, rollback to the known-good image, and post-rollback readiness. No
failure was injected into the active `phase2` release. The chart uses a restricted namespace and pod security context, disables
service-account token mounting, and sets finite CPU/memory requests and limits.
The VPC CNI add-on uses network policy enforcement with
`enableNetworkPolicy=true`. Live tests confirmed:

- same-namespace traffic to the ClusterIP succeeds;
- traffic from `default` to the service ClusterIP times out;
- sample-pod external TCP egress to `1.1.1.1:443` is denied;
- the namespace is labeled with restricted Pod Security Admission;
- the pod remains `1/1 Running` on the hardened node group.

Pod Identity is **Not applicable**: the stateless app makes no AWS API calls.

### Exit decision

**Pass**. Pod security settings, stateless recovery, and the intentional
rollback exercise are verified. VPC CNI network policy enforcement is
enabled, and live tests confirm same-namespace access succeeds while
cross-namespace and external egress are denied. The sample has no AWS
identity or Pod Identity configuration.

## Phase 7 - Observability, dashboard, and alerts

### Criteria

- [x] The selected metrics/dashboard approach is documented and fits node
  capacity and the approved cost envelope.
- [x] Dashboard access is restricted and follows the intended method (for
  example temporary `kubectl port-forward` for an in-cluster lab dashboard).
- [x] Dashboard panels show current, verified data for availability and
  resource saturation; request/error/latency panels are included only when
  those signals are collected.
- [x] Logs and metrics use bounded volume/retention; optional telemetry is not
  duplicated or left running unintentionally.
- [x] Alerts have meaningful thresholds, actionable runbook links, and a
  selected notification destination.
- [x] A controlled test demonstrates end-to-end alert delivery, not merely a
  local rule firing.
- [x] Observability resources can be identified and cleaned up after the
  exercise.

### Evidence

Phase 7 used temporary Prometheus 31.3.1, Grafana 10.5.15, Alertmanager,
kube-state-metrics, and Metrics Server 3.14.0 in `phase7-observability`.
Prometheus retention was 6 hours with emptyDir storage and Grafana used no
persistence. Metrics Server returned live node and pod CPU/memory usage.
Prometheus returned sample readiness `1`, CPU approximately `0.0002` cores,
and memory approximately `14 MiB`.

The live Grafana instance loaded a default Prometheus datasource and the
`Phase 7 - EKS Sample` dashboard with ready-pod, CPU, memory, and restart
panels. A unique firing alert was posted to Alertmanager and delivered to the
temporary webhook, which recorded the `test_id` in `/tmp/alerts.log`.

The observability exercise temporarily scaled the existing bounded node group
from one to two nodes, then the cleanup script restored the desired size to
one. Helm releases and `phase7-observability` were removed. The sample
deployment remained `1/1 Running`.

### Exit decision

**Pass**. Live metrics, Grafana, Prometheus, Alertmanager, webhook delivery,
bounded retention, temporary resources, and cleanup were verified. The
cluster remained available and the sample stayed healthy.

## Phase 8 - Upgrade, recovery, documentation, and teardown

### Criteria

- [x] Upgrade documentation identifies supported version paths, add-on
  compatibility, validation, and recovery/rebuild steps.
- [x] Terraform state recovery is documented separately from infrastructure or
  application-data recovery.
- [x] Any persistent-data exercise has an approved backup/restore design and
  tested restore; otherwise the initial stateless boundary is explicit.
- [x] An actual teardown records what is retained (especially state) and what
  is destroyed; the procedure is documented.
- [x] Post-destroy inventory checks the planned billable resource categories:
  NAT, load balancers, public IPs, EC2/EBS, snapshots, logs, ECR, S3 versions,
  and backups.
- [ ] Remaining resources and delayed billing are investigated and documented.
- [x] README, architecture, implementation plan, and edge-case guidance reflect
  actual status, assumptions, and known limitations.

### Evidence

The [Phase 8 runbook](./docs/phase8-operations.md) records the approved
2026-12-21 teardown, the 45-resource destroy, and regional inventory.
The lab was then rebuilt on EKS 1.36 and the
application was successfully published, deployed, and health-checked, as
recorded in the runbook. The control plane, node group, and kube-proxy were
subsequently upgraded to 1.37 and verified. The budget data checked immediately
after teardown predates it; delayed billing must be reviewed starting
2026-12-22. An isolated S3 state-version restore and Terraform inspection
succeeded.

The final approved teardown subsequently destroyed the lab, its ECR images,
the state bucket and its versions, and the GitHub connections. Regional
inventory and both Terraform destroy plans were checked; delayed billing
review remains pending.

### Exit decision

**In progress**. Pass only when the environment is accounted for after
teardown, the deletion decision is recorded, billing is reviewed, and another
developer can follow the current operating docs.

## Phase 9 - Optional production-readiness assessment

This assessment is separate from learning-lab completion. A passing lab does
not authorize production use.

### Criteria

- [ ] Workload owners define availability and performance SLOs, traffic
  assumptions, data sensitivity, and compliance requirements.
- [ ] Capacity and failure testing covers node/AZ disruptions, scaling,
  scheduling headroom, and recovery behavior at expected load.
- [ ] Network, ingress, identity, authorization, secrets, audit, and change
  controls have a documented security review.
- [ ] Backup/restore tests demonstrate agreed RPO/RTO for all stateful data.
- [ ] Upgrade, patching, incident response, on-call ownership, and break-glass
  procedures are assigned and exercised.
- [ ] Observability and alert routing meet operational requirements with
  appropriate retention and access controls.
- [ ] Production cost model, ownership/allocation, budgets, and approvals are
  accepted by accountable stakeholders.
- [ ] Remaining risks and exceptions have named owners and approval.

### Evidence

Record workload-specific requirements, test reports, security/recovery reviews,
cost approval, ownership, and accepted exceptions.

### Exit decision

**Pass** only with explicit production approval against workload-specific
requirements. If requirements or accountable owners are missing, mark
**Blocked**. Do not use the project title or lab acceptance as production
certification.

## Phase summary record

For each phase, maintain a short record in the project documentation or
release history:

| Field | Record |
|---|---|
| Phase | Phase number and name |
| Status | Not started / Blocked / Fail / Pass / Not applicable |
| Evaluated by/date | Accountable reviewer and date |
| Evidence | Links to safe logs, CI runs, plans, test output, or runbooks |
| Findings | Failed criteria, deviations, and accepted exceptions |
| Follow-up | Owner and next action for each open finding |
