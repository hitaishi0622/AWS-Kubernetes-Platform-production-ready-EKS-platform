# AWS Kubernetes Platform Architecture

**Status:** Phases 0-7 were exercised in a nonproduction lab. Phase 8
teardown, regional inventory, rebuild, upgrade, and an isolated state-version
restore were verified on 2026-12-21; delayed billing follow-up remains pending.
**Last updated:** 2026-12-21 (Asia/Calcutta; live evidence dates vary)
**Related documents:** [`PROBLEM-STATEMENT.md`](PROBLEM-STATEMENT.md), [`PROJECT-CONTEXT.md`](PROJECT-CONTEXT.md), [`implementation-plan.md`](implementation-plan.md), [`edgecase.md`](edgecase.md), [`eval.md`](eval.md)

## 1. Purpose

This document defines the target design for a personal learning project that provisions an AWS Kubernetes platform with Terraform, deploys a sample service through a secure CI/CD path, and practices operations and recovery. The implementation should teach the important platform concepts while keeping AWS resources temporary and recurring charges as low as practical.

The first implementation is a **nonproduction learning lab**, not a production deployment. Production-grade alternatives and the tradeoffs they address are captured here so the project demonstrates both the working system and the design decisions behind it.

## 2. Architecture goals

- Reproducible infrastructure managed in Terraform.
- A working developer path from source change to a versioned deployment on EKS.
- Short-lived credentials for people, CI workflows, and workloads.
- Private application worker nodes and narrowly controlled network access.
- Health, resource, scaling, logging, and alerting practices that can be exercised hands-on.
- A tested application rollback and documented cluster recovery path.
- Clear cost ownership, short-lived exercises, and a verified teardown procedure.

## 3. Proposed system overview

```mermaid
flowchart LR
  Developer[Developer]

  subgraph Github["GitHub"]
    Repo[Protected repository]
    PR[Pull request + required checks]
    Publish[Image publisher workflow]
    Deploy[Helm deploy workflow]
  end

  subgraph AWS["AWS account - eu-north-1"]
    subgraph Identity["GitHub OIDC and IAM"]
      ImageRole[Image publishing role]
      DeployRole[Namespace deploy role]
      InfraRole[Infrastructure role]
      PodRole[Optional Pod Identity role]
    end

    subgraph State["Terraform state"]
      S3[S3 state bucket]
      Lock[Native state lock]
    end

    subgraph Network["VPC - two Availability Zones"]
      Pub[Public subnets]
      Priv[Private subnets]
      NAT[NAT Gateway]
      APICidr[Restricted EKS API access]
    end

    subgraph Compute["Amazon EKS"]
      Control[EKS control plane]
      Nodes[Private managed nodes]
      Service[Counter/Sample ClusterIP Service]
      Pod[Sample pod]
    end

    ECR[Amazon ECR immutable images]
    Logs[Optional CloudWatch logs]
    DemoS3[Optional demo S3 resource]
  end

  Developer -->|Create branch and PR| Repo
  Repo -->|Open PR| PR
  PR -->|Checks pass| Repo

  Repo -->|Merge to main| Publish
  Publish -->|OIDC| ImageRole
  ImageRole -->|Build and push immutable tag| ECR

  Repo -->|Manual main dispatch| Deploy
  Deploy -->|OIDC| DeployRole
  DeployRole -->|Helm upgrade| Service

  Developer -->|Review and approved Terraform plan| InfraRole
  InfraRole -->|Plan/apply| State
  InfraRole -->|Provision| Network
  InfraRole -->|Provision| Compute
  S3 -. state metadata .-> InfraRole

  Pub --> NAT
  NAT --> Priv
  Priv --> Nodes
  Control --> Nodes
  Nodes --> Pod
  Nodes -->|Pull image| ECR
  Service --> Pod
  Pod -->|No AWS permission by default| Logs

  Developer -->|kubectl port-forward| Service
  Pod -. optional workload identity .-> PodRole
  PodRole -. scoped access .-> DemoS3
```

The diagram shows logical relationships, not every AWS-managed control-plane connection. The EKS control plane is AWS-managed and communicates with worker nodes through the cluster networking configuration. Terraform creates the network and cluster; application delivery is handled separately by GitHub Actions and Helm.

## 4. Learning-lab deployment topology

### 4.1 AWS account and region

- Use the existing IAM Identity Center profile `eks-project` for interactive AWS CLI work. The user confirmed the account is a dedicated sandbox; the active SSO identity was verified in that account. The assigned role has broad AdministratorAccess permissions.
- The approved workload region is `eu-north-1`. Do not rely on the CLI default `us-east-1`; set the workload region explicitly in Terraform and deployment workflows.
- Keep IAM Identity Center's home region (`eu-north-1`) distinct from the workload region where relevant.
- Require an explicit Terraform environment/region input and apply consistent project, environment, owner, and expiry tags.
- A USD 40/month monitoring-only AWS Budget is configured in `us-east-1`, with
  actual-spend notifications at 50%, 80%, and 100%, plus a 100% forecast
  notification. AWS reports one email subscriber for each threshold. The user
  confirmed completing the verification email on 2026-12-16; the API does not
  expose confirmation state. Do not create spend just to test a threshold.
  Budget alerts can be delayed and do not stop resources.
- AWS Price List values checked on 2026-12-16: EKS Standard is USD 0.10 per cluster-hour, Stockholm `t3.small` Linux is USD 0.0216/hour, a NAT Gateway is USD 0.046/hour, an in-use public IPv4 address is USD 0.005/hour, and gp3 storage is USD 0.0836/GiB-month. The former node root volume was 20 GiB.
- A script-based baseline estimate is about USD 0.70 for four hours and USD 127.67 for 730 hours of one cluster, one node, one NAT Gateway, its public IPv4 address, and a 20 GiB gp3 volume. It excludes NAT data processing, internet/cross-AZ transfer, CodeBuild job time, ECR, S3 state versions, and CloudWatch logs. The approved budget therefore rules out a continuously running cluster.
- The account-plan API returned no account-plan record, so cost planning conservatively assumes no Free Tier/credits. The user may revise this if credits are later verified.

### 4.2 Network and cluster

- One VPC spanning two Availability Zones, with public and private subnets in each AZ.
- EKS control plane managed by AWS. Use a currently supported Kubernetes version with standard support; confirm its lifecycle at implementation time.
- Worker nodes use private subnets and do not receive public IPv4 addresses.
- One NAT Gateway is the initial cost-reduced egress design for private nodes. Route both private AZs through it only for the learning lab; this introduces an AZ dependency and cross-AZ traffic. The production alternative is one NAT Gateway per AZ or a reviewed set of VPC endpoints.
- EKS API endpoint is public with access restricted to the learner's current public IP where practical. Do not expose it to `0.0.0.0/0`. If the IP changes, update the allow-list rather than opening it broadly. A private endpoint with VPN/managed connectivity is a production option and may add cost/complexity.
- Use private DNS and standard VPC routing. Do not add a public ingress/load balancer in the baseline.
- Use a small bounded managed node group. Before teardown, the lab had one `t3.small` node with a `1/1/2` min/desired/max configuration in private subnets. This was sufficient for the stateless sample but did not provide production capacity or meaningful node-level fault tolerance.
- Keep cluster autoscaler or Karpenter as a staged learning exercise. Configure minimum capacity carefully and scale down when idle; autoscaling does not itself impose a cost ceiling.

### 4.3 Application access

- The sample service is a small stateless HTTP app with `/healthz` and `/readyz` endpoints.
- Expose it internally with a Kubernetes `ClusterIP` Service.
- Access it during the baseline lab with `kubectl port-forward`; do not create an ALB/NLB by default.
- Add an ingress/load balancer only during a focused exercise. Delete it immediately afterward and check for leftover load balancers and public IPv4 addresses.
- Store the image in ECR. Use immutable/versioned image tags (commit SHA or release version); avoid deploying mutable `latest` tags.

## 5. Repository and delivery architecture

The repository separates concerns using this layout:

```text
.
├── app/                 # sample service source and container build
├── chart/               # Helm chart and environment values
├── infra/               # Terraform modules / environment configuration
├── .github/workflows/   # validation, image publish, and deploy workflows
├── docs/                # architecture, operations, recovery, and cost notes
└── .gitignore           # state, credentials, kubeconfig, local build output
```

The Phase 0-5 implementation and the OIDC subject correction are merged to
protected `main`. All four required PR checks pass on the correction PR.

### 5.1 CI workflow

1. Pull request workflow runs formatting, static checks, Terraform validation, Helm lint/template checks, and application checks/build.
2. After merge to protected `main`, an image workflow builds the app and pushes it to ECR with a traceable immutable tag.
3. Lab deployment is manually triggered from an approved ref and assumes a separate deployment role through GitHub OIDC to update the intended EKS namespace with Helm.
4. Deployment verifies rollout health and records the image/chart version. A failed rollout should fail the workflow and be recoverable with Helm rollback.

Use separate roles for infrastructure provisioning and application deployment. Scope trust policies to the intended GitHub organization/repository, branch or protected environment, and audience. Limit permissions to required ECR, EKS access, and associated operations. Do not put AWS access keys in GitHub secrets. Protect production-like environments and require review for infrastructure changes.

For this personal lab, keep Terraform plan/apply/destroy out of pull-request and push-triggered workflows. Allow manual provisioning and teardown only from protected `main`, with an explicit plan review/approval before apply or destroy and a dedicated infrastructure role. Pull-request checks must not receive AWS credentials.

Local Docker is optional. Use GitHub-hosted runners for image builds so local Docker/WSL setup does not block the project.

Current status: the CodeBuild runner and its workflow-job webhook are active
in the VPC, and the runner uses an AVAILABLE GitHub CodeConnections connection.
The repository's `main` branch requires PRs and disallows bypass, force pushes,
and deletion, with zero approvals by user choice. It requires the `App tests`,
`Container build`, `Helm lint and render`, and `Terraform format and validate`
checks; all four passed on PR #2. The `eks-publish` and `eks-lab` environments
are restricted to `main` and have no required reviewers, per user choice. The
publisher and deploy workflows have job-level repository/ref guards before
requesting AWS credentials, and their roles use exact ID-qualified OIDC
subjects.

### 5.2 Terraform state

- Use a remote encrypted S3 backend with versioning and a supported state-locking approach for the Terraform version selected at implementation time.
- Restrict state bucket access to the infrastructure role and authorized operators. State can contain sensitive values even when outputs are masked.
- Never commit state files, backend credentials, plan files, kubeconfig, or secrets.
- Treat state recovery as an operational procedure: retain bucket versioning, document how to inspect/restore a state object, and understand that restoring state does not recreate deleted infrastructure.
- State storage is an ongoing small charge and should be explicitly included in the cleanup decision; retain it only if the project needs to be resumed safely.

## 6. Identity and security boundaries

### 6.1 Human access

- Use IAM Identity Center/SSO and the `eks-project` profile for AWS CLI sessions.
- Avoid root credentials for routine work. The currently assigned `AdministratorAccess` permission set is broad; confirm account isolation before provisioning and reduce permissions as the design becomes known.
- Grant EKS access to specific human roles/groups and map them to Kubernetes access policies/RBAC with the minimum needed permissions.
- Keep local kubeconfig out of source control and protect access to the workstation.

### 6.2 CI access

- GitHub Actions federates through OIDC and assumes short-lived IAM roles.
- Separate Terraform apply access from image publishing and cluster deployment access.
- Restrict the role trust to the exact repository and GitHub ref/environment claims. Use protected branches/environments and reviewed workflow changes.

### 6.3 Pod access to AWS

- Pods receive no AWS permissions by default.
- For a concrete workload-identity exercise, configure EKS Pod Identity for a dedicated Kubernetes service account and a dedicated IAM role.
- Scope the policy to one demo resource and required actions (for example, read-only access to a named S3 prefix). Do not attach broad policies or reuse the node role.
- Remove the association, role, and demo resource after the exercise if the capability is not retained.

### 6.4 Kubernetes workload defaults

- Run as non-root where the image supports it; drop Linux capabilities, use a read-only root filesystem where practical, and set `seccompProfile: RuntimeDefault`.
- Set CPU/memory requests and limits, and add liveness/readiness probes.
- Use a dedicated namespace and service account. Disable service-account token mounting unless needed.
- Apply default-deny network policies and explicit allow rules for required app traffic after verifying that the chosen CNI/network-policy implementation supports enforcement.
- Pin chart and image versions; scan dependencies/images in CI where practical.
- Encrypt EKS secrets at rest using the current supported EKS configuration and avoid placing secret values in Git.

## 7. Scaling and reliability

- Start with two small worker nodes where cost permits. Test pod rescheduling by draining one node and observing the application's readiness and disruption behavior.
- Use resource requests/limits as the basis for scheduling and capacity planning.
- Use a Horizontal Pod Autoscaler as a short exercise after resource metrics are installed. Understand that HPA requires a metrics source and will not scale nodes by itself.
- Exercise node autoscaling in a controlled window, with a low maximum node count and a tested scale-down configuration. Remove/disable it when idle if it could grow unexpectedly.
- Use a PodDisruptionBudget only when the replica/capacity model makes it meaningful; a PDB cannot create extra capacity.
- Production options include multiple NAT gateways, more node capacity, multi-AZ ingress, explicit SLOs, capacity headroom, and tested regional recovery. These increase cost and are outside the always-on learning baseline.

## 8. Observability design

Learning progression should favor cost control and understanding:

1. Begin with Kubernetes events, `kubectl logs`, resource metrics, and application health endpoints.
2. Add a lightweight in-cluster metrics/dashboard stack for a temporary exercise if compatible with cluster capacity. Set retention and resource limits.
3. Optionally forward selected logs to CloudWatch and build a small dashboard/alarms exercise. Set short retention and avoid high-volume debug logs.
4. Add traces only if the sample app has a meaningful request path; use a temporary collector and bounded retention/export.

Do not leave multiple observability stacks running. Managed log, metric, tracing, and dashboard services can charge for ingestion, retention, queries, metrics, and alarms. Estimate and review them before enabling. Alerts should include a runbook link and cover at least availability, error rate, latency, and resource saturation where the selected telemetry supports them.

## 9. Backup, upgrade, and recovery

The baseline app is stateless. Document this explicitly: redeploying it from source and Helm restores the service, but does not restore arbitrary persistent data.

- **Application rollback:** deploy a known prior chart/image version using Helm history/rollback; verify readiness and record the event.
- **Cluster upgrade:** check supported EKS version paths and add-on compatibility; update a disposable environment; upgrade control plane and managed node groups in the documented order; verify workloads and add-ons. EKS offers a conditional, time-limited control-plane rollback for eligible in-place upgrades; check its current prerequisites and retain a separate rebuild plan.
- **Infrastructure recovery:** keep Terraform code and state protected. Recreate disposable infrastructure from reviewed code when appropriate. State backup/versioning helps recover Terraform metadata, but infrastructure resources and data require their own backups.
- **Persistent data exercise:** if adding a stateful component, define its backup target, encryption, retention, restore test, and cleanup before creating it. Backups/snapshots can continue to incur charges after cluster teardown.
- **Disaster recovery:** for this lab, use documented rebuild from code in the same region. Cross-region standby and replicated data are production topics that materially increase cost.

See the [Phase 8 operations runbook](./docs/phase8-operations.md) for upgrade,
state recovery, rebuild, and teardown procedures and their exercise status.

## 10. Cost model and guardrails

The main recurring/usage-sensitive cost categories are:

- EKS cluster control-plane time.
- EC2 worker-node hours and attached EBS storage.
- NAT Gateway hours, public IPv4 addresses, and data processing.
- Load balancers and their public IPv4 addresses if ingress is enabled.
- ECR image storage and image transfer.
- CloudWatch logs, custom metrics, alarms, and queries if enabled.
- S3 state storage/versioning, backups, snapshots, and any demo data.
- Data transfer, especially cross-AZ, internet egress, and NAT processing.

Guardrails:

- Set an AWS Budget with email alerts before provisioning; understand that billing notifications may be delayed and budgets do not stop resources.
- Tag billable resources with project, environment, owner, and expiry where supported.
- Keep the learning cluster ephemeral: start it only for planned sessions and tear it down after the exercise. EKS and network charges accrue while resources exist even if no app traffic is sent.
- Default to no ALB, no managed tracing, short log retention, small bounded node capacity, and one NAT for the cost-reduced lab.
- Avoid creating multiple environments at once. Keep node autoscaling max low.
- Before apply, inspect the Terraform plan and current region pricing. After destroy, inspect the AWS console/CLI for remaining NAT gateways, load balancers, Elastic/Public IPs, EC2/EBS volumes, snapshots, log groups, ECR images, S3 versions, and backups.
- Keep or delete Terraform state intentionally; do not remove the only state copy before confirming the infrastructure is gone.
- Check Cost Explorer/Billing after teardown because some charges appear with a delay.

No exact cost is promised by this architecture. Actual charges depend on region, runtime, usage, pricing changes, account credits, and cleanup completeness. Re-estimate before each cloud exercise.

## 11. Production architecture changes

If adapting beyond a personal lab, review at least these changes before calling it production-ready:

| Area | Learning lab | Production direction |
|---|---|---|
| Network egress | One shared NAT, documented AZ dependency | NAT per AZ or validated VPC endpoint strategy |
| Cluster API | Public endpoint restricted to operator IP | Private endpoint and managed operator connectivity, or tightly governed public access |
| Capacity | Two small nodes, low maximum | Capacity sized to SLOs, disruption budgets, and failure scenarios |
| Ingress | Port-forward by default | Managed ingress/load balancing, TLS, DNS, WAF as appropriate |
| Identity | SSO and separate CI roles | Least privilege, regular access review, break-glass design |
| Observability | Basic metrics/logs, short retention | SLO-based alerts, durable centralized logs/traces, on-call runbooks |
| Recovery | Rebuild stateless app; optional brief data exercise | Tested backups, restore objectives, retained recovery copies, regional strategy as required |
| Change control | Reviewed Terraform and workflow changes | Enforced approvals, policy checks, drift detection, change records |
| Cost | Single ephemeral environment | Budgets, allocation, capacity commitments where justified, continuous optimization |

These production choices depend on service availability, data sensitivity, compliance, recovery objectives, team operations, and budget. They should be decided rather than copied mechanically.

## 12. Decisions and current gaps

- Before teardown, the lab in `eu-north-1` had cluster `eks-platform-lab`, one
  Ready `t3.small` node, active CoreDNS/VPC CNI/kube-proxy add-ons, and a
  restricted public EKS endpoint. Private endpoint access supported the
  VPC-connected CodeBuild runner.
- Before teardown, ECR `eks-platform-sample` contained image
  `7079cd252535f34c10ac17d6ab11bd7767835df0` with digest
  `sha256:7f91e2039cb316e9ed7d481f682143b765a438b9bede98b7e5bf31fb26cffbdc`.
  Helm release `phase2` had one available replica in `eks-platform-demo`.
  The cluster, ECR repository and images, and runner were destroyed on
  2026-12-21, then rebuilt on EKS 1.36 and upgraded to 1.37. The current deployment has one
  available replica using image tag `d88b0179c09f0998e45161c0c46a459c803a27e4`.
- The last verified node replacement uses an encrypted launch template and
  encrypted 20 GiB gp3 root volume; recheck current state before operations.
- The former GitHub infrastructure role had no attached permissions. A
  generated Autopilot baseline was not attached because it included wildcard
  resources and destructive IAM actions. A scoped policy and explicit
  authorization are required before a recreated role can provision infrastructure.
- The user confirmed completing the budget verification email on 2026-12-16;
  its status is not observable from the Budgets API. A controlled rollback
  test on a temporary release restored its
  known-good image after an intentionally failed upgrade; the then-active `phase2`
  release remained unchanged.
- GitHub `main` requires PRs, zero approvals, no bypass, and all four PR checks.
  The `eks-publish`/`eks-lab` environments are restricted to `main` with no
  required reviewers, per the user's choice. The user selected zero required
  PR approvals as a separate policy.
- Phases 6 and 7 have recorded workload-hardening and observability exercises.
  Phase 8 teardown, regional inventory, rebuild, upgrade, and an isolated
  state-version restore were verified; delayed billing follow-up remains
  pending. The state bucket and two separately created GitHub connections were
  retained.

## 13. Acceptance checks for the architecture

- A developer can follow the documented pull-request-to-EKS path without long-lived AWS keys.
- Terraform creates and destroys the lab predictably, with access and cost boundaries understood.
- The sample runs with probes, resource bounds, safe pod defaults, and the intended network policy.
- Optional pod AWS access is demonstrably limited to its dedicated role and resource.
- A deployment rollback and a cluster rebuild/upgrade procedure are documented and exercised or clearly marked pending.
- The dashboard/alerts identify useful service and resource conditions without uncontrolled telemetry cost.
- Teardown verification identifies and removes billable leftovers while preserving any deliberately retained state or project artifacts.
