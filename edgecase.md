# Edge Cases and Safe Handling

This checklist is based on the proposed learning-lab architecture and
implementation plan. It describes expected behavior and verification steps for
failure cases; it does not mean the cases have already been implemented or
tested. Use it as each project phase is built.

The project is initially a disposable, stateless, nonproduction EKS lab. Do not
treat the lab topology as production-ready or relax security and cost controls
to make a demo pass.

## 1. Account, region, and cost gates

| Edge case | Safe handling | Verify |
|---|---|---|
| AWS account is shared, its isolation is unclear, or the active identity is not the expected SSO role | Stop before provisioning. Confirm the account and role; do not use root credentials or assume the CLI's default profile is safe. | Confirm AWS account ID, active role, and approved `eks-project` profile before planning or applying. |
| Workload region is unset, unsupported, or differs from the intended region | Do not let a CLI default silently choose the region. Set it explicitly in the Terraform environment and workflow configuration. | Review the region in the Terraform plan, EKS/ECR resources, and deployment workflow. |
| Budget, credits, or cost ceiling is unknown | Do not apply infrastructure until the owner and acceptable cost are agreed. A budget alert is notification only, not a spending cap. | Confirm alert configuration and review regional pricing before each lab exercise. |
| Cost alert arrives late or estimated spend is exceeded | Stop optional exercises and inspect live billable resources; do not assume an alert prevents further charges. | Check EKS, EC2/EBS, NAT, public IPv4, load balancers, telemetry, ECR, S3 state versions, and backups. |
| GitHub-hosted runner or local environment lacks a requested tool | Keep local Docker/WSL setup optional. Add or pin the required tool in CI; do not move AWS credentials to a developer machine as a shortcut. | Confirm PR checks can run on the chosen hosted runner before AWS deployment work. |

## 2. Terraform state and infrastructure changes

| Edge case | Safe handling | Verify |
|---|---|---|
| Remote state backend is missing or not initialized | Treat backend setup as a controlled bootstrap step. Do not apply the main infrastructure with an accidental local state file. | Confirm the configured backend, encryption, versioning, access policy, and locking before apply. |
| State lock is held or Terraform exits unexpectedly | Wait and inspect the lock owner and active operation. Never force-unlock until the lock is confirmed stale and no apply is running. | Re-run a plan after resolving the lock; inspect the plan for unexpected create, replace, or delete actions. |
| Terraform reports drift or proposes unexpected replacement/deletion | Stop and review the plan with the resource owner. Do not accept broad changes just to get a green apply. | Compare state, configuration, and live resources; require explicit review for destructive changes. |
| Apply fails partway through | Preserve the error and state, correct the root cause, and re-plan. Do not manually delete partially created resources without reconciling Terraform state. | Run a fresh plan and inspect cloud resources before retrying. |
| Destroy fails or leaves billable resources | Keep state until resources are accounted for. Resolve dependencies and inspect leftovers before another destroy attempt. | Check NAT gateways, load balancers, public IPs, EC2/EBS, snapshots, EKS, log groups, ECR, S3 versions, and backups. |
| State version is restored | Remember that state restoration recovers Terraform metadata, not deleted AWS resources or application data. | Compare restored state to live infrastructure and plan carefully before any apply. |
| A resource is manually removed in the AWS console | Do not assume Terraform has noticed or that the system is recovered. Inspect refreshed state and plan before action. | Confirm the next plan shows only the intended repair. |

## 3. Network, cluster access, and compute

| Edge case | Safe handling | Verify |
|---|---|---|
| Operator public IP changes and EKS API access fails | Update the restricted allow-list through the reviewed configuration. Never open the endpoint to `0.0.0.0/0` as a workaround. | Confirm the intended operator can connect and the endpoint remains restricted. |
| EKS API is reachable but nodes do not join or become Ready | Inspect subnet routes, available IPs, security groups, node role, cluster version, and required outbound connectivity. | Check EKS node-group health, Kubernetes node conditions, and relevant AWS events before changing access. |
| One shared NAT Gateway or its Availability Zone has an outage | Expect private-node egress to be impaired; this is a known lab availability tradeoff. Do not represent the single-NAT design as AZ-resilient. | Check node/app health separately from external image pulls or AWS API calls; use the documented recovery path. |
| VPC subnet IP capacity is insufficient | Stop scaling and inspect subnet allocation and pod/node IP usage. Do not repeatedly increase node count without capacity review. | Confirm sufficient subnet address space for nodes and expected pods before scaling. |
| Pod remains Pending because nodes lack capacity or requests are too large | Inspect scheduling events, node allocatable resources, and requests/limits. Correct the sizing or use the approved bounded capacity change. | Verify the pod schedules without removing its resource bounds. |
| A node drain or failure leaves the service unavailable | Check replicas, readiness, scheduling capacity, and disruption settings. Two small nodes are a lab exercise, not a production availability guarantee. | Observe rescheduling and service readiness; do not assume a PDB creates capacity. |
| HPA is configured but does not scale | Confirm a metrics source is installed and reporting. HPA scales pods, not worker nodes. | Inspect HPA conditions and metrics; keep node autoscaling a separate, bounded exercise. |
| `kubectl` client is incompatible with the EKS version | Use a supported client version within the project's documented compatibility range. | Check client and server versions before troubleshooting access as an IAM/network problem. |

## 4. CI, image publishing, and deployment

| Edge case | Safe handling | Verify |
|---|---|---|
| A pull request from a fork or untrusted branch requests AWS access | Do not grant AWS credentials or OIDC deployment access to untrusted PR workflows. Keep PR checks credential-free. | Confirm the workflow only assumes AWS roles on approved protected refs/environments. |
| GitHub OIDC role assumption fails | Check repository, branch/environment, audience, and trust-policy claims. Do not broaden the trust to all repositories or branches. | Confirm the exact approved workflow can assume the intended role and other refs cannot. |
| CI can push images but can also administer the cluster, or deployment can publish arbitrary images | Separate infrastructure, image-publish, and cluster-deploy roles and permissions. | Review role policies and prove each role has only its intended access. |
| Immutable ECR tag already exists | Use a unique commit SHA or release tag. Do not overwrite or switch to mutable `latest` to bypass the collision. | Confirm the pushed tag resolves to the intended image digest. |
| ECR push succeeds but the cluster cannot pull the image | Check image URI, region/account, node pull permissions, image digest/tag, and ECR availability. | Verify the pod event and ECR image metadata; keep the image-pull role separate from the CI push role. |
| Image scan reports a critical issue or the image is from an unexpected digest | Block promotion according to the agreed scan policy; inspect and rebuild from a corrected dependency/base image. | Record scan findings and confirm the deployed digest matches the reviewed artifact. |
| Two deployment workflows race or a newer release overtakes an older one | Serialize deployments to the same cluster/namespace and use immutable artifact references. | Verify workflow concurrency and confirm the live Helm release uses the intended commit/image. |
| Helm rollout fails or readiness never succeeds | Fail the workflow, preserve Helm/Kubernetes events and logs, and roll back to a known prior release if appropriate. Do not report success based only on command submission. | Confirm rollout status and app readiness after rollback; record the release/image version. |
| Deployment targets the wrong cluster, region, or namespace | Fail closed unless the target is explicitly configured and reviewed. | Log and verify account, region, cluster, and namespace before applying Helm. |

## 5. Application, identity, and Kubernetes policy

| Edge case | Safe handling | Verify |
|---|---|---|
| `/healthz` succeeds while the app cannot serve requests | Keep liveness focused on whether the process is alive; use readiness to control whether it receives traffic. Define checks for the stateless app rather than inventing dependencies. | Simulate an unavailable serving state and verify readiness removes the pod from service without causing endless restarts. |
| App startup is slower than the liveness threshold | Tune probe delays/thresholds based on observed startup. If startup characteristics warrant it, use a startup probe rather than weakening ongoing health checks. | Verify a normal slow start reaches Ready and a genuinely unhealthy process is still detected. |
| Read-only root filesystem or non-root settings break the app | Fix the app/container to write only to intended temporary paths or adjust only the incompatible control with documented rationale. Do not remove all pod hardening by default. | Test the built image and deployed pod with the intended security context. |
| Default-deny NetworkPolicy blocks DNS or required app traffic | Confirm the selected EKS CNI/network-policy implementation supports and enforces the policy. Add narrowly scoped DNS and app-flow rules only as needed. | Test both an allowed path and a prohibited path; do not assume that applying a policy means it is enforced. |
| Pod Identity returns AccessDenied or no credentials | Verify the service account, Pod Identity association, role trust, region, and exact resource/action. Keep pod permissions disabled unless the sample needs AWS access. | Test both the intended allowed operation and an out-of-scope denied operation; never fall back to broad node-role permissions. |
| Kubernetes Secret or credential appears in Git, logs, plan output, or image layers | Stop publication/deployment, revoke or rotate the exposed credential, remove it from the source path, and assess exposure history. | Scan repository, CI logs/artifacts, image, and Terraform state handling; masking alone is not remediation. |
| Resource limits cause OOMKilled or throttling | Inspect events and measured usage; adjust requests/limits based on evidence while retaining finite bounds. | Run the representative workload and confirm the pod remains within the intended capacity envelope. |
| Service is not reachable outside the cluster | This is expected in the baseline: the service is ClusterIP-only and accessed using `kubectl port-forward`. Public ingress requires an approved focused exercise and cost/security review. | Confirm no unintended public load balancer or public service was created. |

## 6. Dashboard, metrics, and alerts

| Edge case | Safe handling | Verify |
|---|---|---|
| Dashboard shows no data | Check scrape/export configuration, labels, selected time range, and metrics-source health before changing dashboard queries. | Confirm a known test metric appears and its timestamp is current. |
| Request rate, error rate, or latency panels are empty | The app may not expose those metrics yet. Instrument only the signals needed; do not label missing data as zero or healthy. | Generate a controlled test request and verify the metric is collected and displayed. |
| Monitoring stack consumes too much node capacity | Reduce retention/scrape scope or stop the optional stack; retain the basic `kubectl` diagnostic path. | Compare resource requests/usage and service scheduling before and after the exercise. |
| Alert fires continuously or not at all | Check the measured signal, thresholds, evaluation window, and notification integration. Avoid suppressing alerts without understanding the cause. | Trigger one safe test condition and confirm the expected alert reaches its destination. |
| Alert destination is unavailable | Document the outage and use the alternate operator procedure. A local Grafana page or Prometheus rule alone does not prove notification delivery. | Verify end-to-end delivery to the selected destination and note any external service costs. |
| Logs, metrics, traces, or queries grow unexpectedly | Reduce volume and retention and disable optional telemetry that is not part of the exercise. | Review ingestion, retention, and query costs; remove unused collectors and log groups when appropriate. |
| Dashboard is inaccessible after the lab ends | This is expected when using temporary `kubectl port-forward` or an in-cluster stack that was removed. | Document the access method and confirm no public dashboard endpoint was left exposed. |

## 7. Upgrade, recovery, and teardown

The [Phase 8 runbook](./docs/phase8-operations.md) records the verified
teardown, rebuild, upgrade, and an isolated state-version restore drill.
Delayed billing follow-up remains unverified.

| Edge case | Safe handling | Verify |
|---|---|---|
| EKS upgrade path or add-on compatibility is unclear | Pause the upgrade. Check currently supported version paths and add-on compatibility, then test in the disposable lab. | Record pre-upgrade versions and post-upgrade control-plane, node, add-on, and workload health. |
| Control-plane upgrade succeeds but nodes or workloads fail | Follow the documented node/add-on recovery or rebuild procedure; do not assume the control plane can be downgraded. | Confirm workload health and identify a known-good replacement/rebuild path. |
| Application rollback is requested after a database/schema change | The initial app is stateless and has no persistent database. If state is later added, define backward-compatible migrations and backup/restore before the change. | Confirm rollback does not claim to restore data that was never backed up. |
| Terraform state is lost or corrupted | Use the protected state version/recovery procedure, then compare with live infrastructure before applying. | Do not recreate or destroy resources based solely on a guessed state file. |
| Cluster deletion succeeds but billable resources remain | Keep the cleanup checklist open and inspect each resource category and region. | Verify NAT gateways, load balancers, public IPv4, volumes, snapshots, logs, ECR, S3 versions, and backups. |
| Terraform state is intentionally retained or deleted | Decide explicitly. Retaining state costs storage; deleting it too early can make remaining resources harder to manage. | Preserve the only state copy until infrastructure is verified gone, unless retention is intentionally part of the plan. |
| Billing still shows charges after teardown | Billing data can lag. Check resource inventory and billing periods before concluding cleanup failed or deleting retained project artifacts. | Recheck after the billing data updates and document any expected residual charges. |

## 8. Operational rules

- Stop on unclear account, region, role, cost, or destructive Terraform plan.
- Do not resolve failures by opening the EKS API broadly, granting administrator
  access, using long-lived AWS keys, or attaching broad permissions to pods.
- Keep the sample stateless and the baseline service private unless a reviewed
  learning exercise explicitly changes that boundary.
- Preserve logs, events, plan output, and release/image identifiers needed to
  diagnose a failure; do not include credentials or secret values.
- Mark an edge case as tested only after a controlled exercise and recorded
  evidence. Otherwise label it planned or unverified.
- For production adoption, define service-specific SLOs, recovery objectives,
  capacity, ownership, compliance, and cost controls separately; this checklist
  does not certify production readiness.
