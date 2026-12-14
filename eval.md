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

## Phase 0 - Prerequisites and cost envelope

### Criteria

- [ ] Project AWS account isolation is confirmed, or provisioning is blocked.
- [ ] Workload region, account/profile, budget ceiling, and alert recipient are
  recorded.
- [ ] Budget notification exists before long-lived infrastructure is created;
  stakeholders understand that it does not cap or stop spend.
- [ ] Current cost assumptions and planned runtime are compatible with the
  monthly limit; an alert is not treated as a hard cap.
- [ ] Budget notification subscriber is configured and confirmed if AWS
  requires confirmation; no test spend is created just to trigger an alert.
- [ ] GitHub repository, organization, and protected-branch/environment
  approach are recorded.
- [ ] PR workflows have no AWS credentials; Terraform apply/destroy require a
  manual trigger from protected `main` and explicit review/approval.
- [ ] Cost estimates use the confirmed credit status or an explicit
  no-credit assumption.
- [ ] Sample app language and hosted-runner build approach are selected.
- [ ] Major regional cost drivers and proposed lab topology are reviewed.

### Evidence

Record the approved account/region decision, budget configuration, repository
decision, cost estimate date/source, and reviewed topology. Do not include
credentials or the budget recipient's email address in repository documents.

### Exit decision

**Pass** only when account isolation, region, budget ceiling, repository,
branch/deployment policy, credit/Free Tier status (or explicit no-credit
assumption), notification subscription (confirmed if prompted), and
cost-reviewed runtime are recorded. Otherwise **Blocked**; do not run
Terraform apply.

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
protection and hosted-runner CI checks remain open implementation tasks; no AWS
infrastructure is required for this acceptance gate.

## Phase 2 - Container, Helm, and pull-request validation

### Criteria

- [ ] A GitHub-hosted runner builds the container image successfully without
  requiring Docker/WSL on the developer's machine.
- [ ] Helm lint and template rendering pass with the lab values.
- [ ] Rendered resources include the intended Deployment and ClusterIP Service,
  health probes, resource requests/limits, and configurable image reference.
- [ ] Supported pod hardening defaults are present and compatible with the
  application.
- [ ] Pull-request checks run app tests, build, Terraform checks, and Helm
  checks as applicable.
- [ ] Pull-request validation does not receive AWS deployment credentials.

### Evidence

Record the workflow run and commit, test/build status, Helm lint/template
output, and a review of the rendered workload security/resource settings.

### Exit decision

**Pass** when a clean pull request passes all applicable checks with no AWS
credentials. A local Docker installation is not an acceptance requirement.

## Phase 3 - Terraform foundation and AWS identity model

### Criteria

- [ ] Terraform formatting and validation pass for the selected configuration.
- [ ] Remote state uses the approved encryption, versioning, access, and locking
  design; the main infrastructure does not silently use local state.
- [ ] The plan describes the intended two-AZ VPC, private worker subnets, EKS,
  bounded managed node group, ECR, and tags.
- [ ] The EKS endpoint is restricted to the approved access path; no
  unrestricted public CIDR is present.
- [ ] Human, infrastructure, image-publishing, and cluster-deployment access
  are separated and scoped.
- [ ] GitHub OIDC trust is restricted to the intended repository and approved
  refs/environments; long-lived AWS keys are not used.
- [ ] ECR image tags are immutable and image retention/scanning choices are
  documented with cost implications.
- [ ] EKS and add-on versions are currently supported at implementation time.
- [ ] A human reviews the plan, exposure, and estimated costs before any apply.

### Evidence

Record Terraform format/validation output, a reviewed plan summary, backend
configuration review, IAM/OIDC trust review, ECR settings, and the version
compatibility check. Redact sensitive values from stored plan output.

### Exit decision

**Pass** when the configuration and access model are reviewed and the plan fits
the approved cost ceiling. If any role, network exposure, or destructive plan
is unclear, mark **Blocked**.

## Phase 4 - Provisioning and cluster access

### Criteria

- [ ] The applied resources match the approved Terraform plan; deviations are
  explained and approved.
- [ ] VPC routes and subnets match the design; worker nodes have no public
  IPv4 addresses.
- [ ] Node group min/desired/max values are bounded as approved.
- [ ] The EKS endpoint remains restricted to intended operators.
- [ ] Intended operator access works; unauthorized identity access is denied.
- [ ] Nodes and core cluster add-ons report healthy/ready status.
- [ ] Project/environment/owner/expiry tags are present where supported.
- [ ] Actual provisioned resource categories and cost assumptions are recorded.

### Evidence

Record the apply result, resource inventory, access checks, node/add-on health,
and any deviations. Do not store kubeconfig secrets or credentials.

### Exit decision

**Pass** when cluster, network, node, and access checks succeed with no
unintended public exposure. Otherwise stop and fix the root cause before
application deployment.

## Phase 5 - Build, publish, and deploy

### Criteria

- [ ] A protected workflow builds and publishes an image tagged with an
  immutable commit SHA or release identifier.
- [ ] GitHub OIDC authenticates the workflow with short-lived credentials;
  static AWS keys are absent.
- [ ] The published ECR image and digest match the workflow's build.
- [ ] The deploy role is separate from the image-publish role and has only
  required cluster deployment permissions.
- [ ] Deployment explicitly targets the approved account, region, cluster, and
  namespace.
- [ ] Helm deployment completes and Kubernetes reports the workload Ready.
- [ ] A failed rollout fails the workflow and leaves enough evidence to
  diagnose/rollback.
- [ ] Forks and unapproved refs cannot obtain AWS permissions.

### Evidence

Record PR and deployment workflow run IDs, commit, image tag/digest, target
cluster/namespace, Helm revision, and rollout status. Exclude credentials.

### Exit decision

**Pass** when a reviewed change completes the documented source-to-ECR-to-EKS
path and the deployed image can be traced to its source commit.

## Phase 6 - Workload hardening and recovery

### Criteria

- [ ] Probes, finite resource requests/limits, namespace, and service-account
  settings match the design.
- [ ] Pod security settings are enabled where compatible, or an exception is
  documented with rationale.
- [ ] Network policies are tested and enforced by the selected CNI; an applied
  policy alone is not evidence of enforcement.
- [ ] Pods have no AWS permissions by default.
- [ ] If Pod Identity is in scope, allowed operations succeed and out-of-scope
  operations are denied for the dedicated role/resource.
- [ ] An intentionally failed or unhealthy release is detected and rolled back
  to a known-good chart/image revision.
- [ ] The stateless recovery boundary is documented; no nonexistent app-data
  backup is claimed.

### Evidence

Record rendered/deployed workload settings, allowed/denied network and IAM
checks, rollout failure/rollback details, and post-rollback readiness. Mark
Pod Identity **Not applicable** when the app has no AWS API need and document
that decision.

### Exit decision

**Pass** when required security controls behave as intended and rollback
restores service readiness.

## Phase 7 - Observability, dashboard, and alerts

### Criteria

- [ ] The selected metrics/dashboard approach is documented and fits node
  capacity and the approved cost envelope.
- [ ] Dashboard access is restricted and follows the intended method (for
  example temporary `kubectl port-forward` for an in-cluster lab dashboard).
- [ ] Dashboard panels show current, verified data for availability and
  resource saturation; request/error/latency panels are included only when
  those signals are collected.
- [ ] Logs and metrics use bounded volume/retention; optional telemetry is not
  duplicated or left running unintentionally.
- [ ] Alerts have meaningful thresholds, actionable runbook links, and a
  selected notification destination.
- [ ] A controlled test demonstrates end-to-end alert delivery, not merely a
  local rule firing.
- [ ] Observability resources can be identified and cleaned up after the
  exercise.

### Evidence

Record dashboard screenshots or exports without sensitive data, metric source,
retention, resource/cost choices, test condition, alert rule, notification
delivery, and cleanup method.

### Exit decision

**Pass** when an operator can find a simulated service/cluster issue, see
supporting telemetry, receive the test alert, and follow its runbook. Empty
panels or unverified notifications do not pass.

## Phase 8 - Upgrade, recovery, documentation, and teardown

### Criteria

- [ ] Upgrade documentation identifies supported version paths, add-on
  compatibility, validation, and recovery/rebuild steps.
- [ ] Terraform state recovery is documented separately from infrastructure or
  application-data recovery.
- [ ] Any persistent-data exercise has an approved backup/restore design and
  tested restore; otherwise the initial stateless boundary is explicit.
- [ ] Teardown procedure records what is retained (especially state) and what
  is destroyed.
- [ ] Post-destroy inventory checks the planned billable resource categories:
  NAT, load balancers, public IPs, EC2/EBS, snapshots, logs, ECR, S3 versions,
  and backups.
- [ ] Remaining resources and delayed billing are investigated and documented.
- [ ] README, architecture, implementation plan, and edge-case guidance reflect
  actual status, assumptions, and known limitations.

### Evidence

Record upgrade/rebuild exercises or their pending status, teardown result,
post-destroy inventory, retained-resource decision, billing follow-up date, and
updated documentation.

### Exit decision

**Pass** when the environment is accounted for after teardown, retained state
is intentional, and another developer can follow the current operating docs.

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
