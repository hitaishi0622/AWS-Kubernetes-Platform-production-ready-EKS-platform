# Terraform infrastructure

Terraform defines the state bootstrap, lab network, EKS, ECR, OIDC roles, and
CodeBuild deployment runner. The lab in account `237468938923` and region
`eu-north-1` was destroyed and rebuilt on 2026-12-21. The cluster was rebuilt
on EKS 1.36 and upgraded to 1.37 using local, ignored `terraform.tfvars`
overrides. It was subsequently destroyed again, including its state bucket.
Live-resource details below are historical evidence, not current deployment
status. Recreating the lab requires a new bootstrap and reviewed inputs.
This file records lab limitations and the boundary
between manual infrastructure changes and automated app delivery.

## Layout

- `bootstrap/` creates the versioned, encrypted S3 Terraform state bucket.
- `envs/lab/` composes the VPC, EKS, ECR, and IAM modules.
- `modules/vpc/` creates a two-AZ VPC, public/private subnets, one NAT gateway,
  routes, and tags.
- `modules/eks/` creates the Standard-mode cluster, managed node group,
  pinned add-ons, and cluster access entries.
- `modules/ecr/` creates an immutable, scan-on-push repository with retention.
- `modules/iam/` creates the GitHub OIDC provider and separate infrastructure,
  image-publish, and cluster-deploy roles.

The EKS public API endpoint is enabled only with explicit public CIDR values.
The lab rejects `0.0.0.0/0` and requires at least one operator CIDR.

## State setup

Create a globally unique S3 bucket before initializing the lab environment.
The bootstrap configuration uses AES256 encryption, versioning, public-access
blocks, and bucket-owner controls. Native S3 state locking is configured with
Terraform `use_lockfile`; DynamoDB is not required.

```powershell
Set-Location infra/bootstrap
terraform init -backend=false -input=false
terraform fmt -check
terraform validate
terraform plan
# Apply only after the state-bucket plan is reviewed.
terraform apply
```

Copy `envs/lab/backend.hcl.example` to `backend.hcl`, set the unique bucket
name, and initialize the lab environment:

```powershell
Set-Location ../envs/lab
Copy-Item backend.hcl.example backend.hcl
terraform init -backend-config=backend.hcl -reconfigure
```

Do not commit `terraform.tfstate`, `.terraform/`, plan files, kubeconfig,
credentials, or real `terraform.tfvars`.

## Required review inputs

Copy `terraform.tfvars.example` to `terraform.tfvars` and replace the sample
operator CIDR. Set human SSO role ARNs explicitly. The infrastructure role
currently has no attached managed or inline permissions. An isolated
no-refresh plan was analyzed with IAM Policy Autopilot; its baseline included
four wildcard-resource statements and destructive IAM actions despite
describing only resource creation. It was not attached or applied, and its
temporary plan files were removed. Do not attach that baseline. Generate and
review a scoped policy from the actual intended Terraform changes, then obtain
explicit authorization before attaching it.

Post-upgrade lab pins (local `terraform.tfvars` overrides):

- Region: `eu-north-1`
- Kubernetes: `1.37`
- VPC CNI: `v1.23.3-eksbuild.2`
- CoreDNS: `v1.14.7-eksbuild.42`
- kube-proxy: `v1.37.0-eksbuild.48`
- Node default: `t3.small`
- Bounds: `1` minimum, `1` desired, `2` maximum
- NAT: one shared NAT gateway

Versions were checked through the AWS CLI on 2026-12-21. Repository defaults
remain at 1.37; re-check compatibility before any future apply because
AWS-supported versions and add-on builds can change.

## Plan and apply

Before any follow-on apply:

1. Confirm the account/profile and region.
2. Review the backend bucket and access controls.
3. Replace the example public CIDR with the approved operator `/32` or `/32`
   range.
4. Run `terraform plan -out=phase3.tfplan`.
5. Review creates/replacements/deletes, public exposure, role trust subjects,
   and EKS/add-on versions.
6. Estimate EKS, EC2, EBS, NAT, public IPv4, ECR, and state charges.
7. Merge the implementation to protected `main` after the required PR checks.
   Dispatch `.github/workflows/terraform-lab.yml` from `main`; it creates a
   fresh plan and automatically applies only if the plan exactly matches the
   intended encrypted-node-group replacement. Unexpected plan changes stop
   before apply. No saved local plan is uploaded or reused.

The managed node group uses a custom launch template to encrypt its 20 GiB
gp3 root volume with the regional AWS-managed EBS key. The current node group
was created without a custom launch template, so Terraform replaces it with a
new, differently named node group. `create_before_destroy` keeps the old group
until the replacement is active; expect temporary overlap of two nodes and
workload rescheduling. Review this replacement and its temporary cost before
applying.

An alternative is enabling EBS encryption by default in `eu-north-1`. That
regional setting applies to all newly created EBS volumes and snapshot copies,
not existing volumes. It would not replace the managed node group, but the
existing worker instance still must be rotated to get an encrypted root
volume. Both approaches retain standard EC2 and gp3 storage charges; the
scoped launch-template approach was chosen to avoid changing the encryption
default for unrelated resources in the Region.

GitHub OIDC role trust uses the immutable owner and repository IDs in the
environment-qualified `sub` claim. The failed image-publish run presented
`repo:hitaishi0622@108267300/AWS-Kubernetes-Platform-production-ready-EKS-platform@1496613920:environment:eks-publish`;
the role still trusted the older name-only subject. PR #2 updated the lab
configuration to use these IDs, and the approved plan changed only the three
existing IAM role trust policies (`0` added, `3` changed, `0` destroyed). The
live publisher and deploy roles now have exact `StringEquals` subjects; the
infrastructure role also remains limited to its exact environment subject but
has no attached permissions. Do not replace these conditions with a wildcard.

## Phase 4 applied state

The lab was provisioned in account `237468938923`, region `eu-north-1`, on
2026-12-16:

- Cluster: `eks-platform-lab`, Kubernetes `1.37`, Standard mode
- VPC: `10.20.0.0/16`
- Private subnets: `10.20.128.0/20`, `10.20.144.0/20`
- Public subnets: `10.20.0.0/20`, `10.20.16.0/20`
- NAT gateway: `nat-0d74e4b6f77bbc38e`
- Public API CIDR: `49.206.19.153/32`
- Node group: `t3.small`, `1/1/2`, private subnet placement
- ECR: `eks-platform-sample`
- Terraform state: `eks-platform-state-237468938923`

The historical kubeconfig is stored locally as `eks-platform-lab.kubeconfig`
and ignored by Git; it no longer points to a running cluster. There is no
four-hour runtime gate for this personal learning project. A rebuilt cluster,
worker, and NAT gateway incur charges while running.

The VPC CNI add-on configuration enables Kubernetes network policy
enforcement with `"enableNetworkPolicy":"true"`. The sample namespace uses
restricted Pod Security Admission and the chart applies default-deny ingress/
egress NetworkPolicies plus same-namespace service and DNS allowances.

The guarded Terraform workflow is merged through PR #6 and PR #7. A protected
run reached an exact `1 to add, 0 to change, 1 to destroy` continuation plan
and created launch template `lt-0b976e7eaddfff87b`. The temporary inline
policy exceeded neither IAM inline nor role limits and completed the replacement.
Node group `eks-platform-lab-nodes-encrypted` is ACTIVE and Ready. The old
node group is gone. Instance `i-071a74fcb07956a02` has encrypted root volume
`vol-0344102e0a99494a2`. The temporary inline policy was deleted and
`infrastructure_managed_policy_arns` remains empty.

## GitHub deployment runner

The deployment workflow uses an ephemeral AWS CodeBuild-hosted GitHub Actions
runner in the VPC's private subnets. It can reach the EKS private endpoint
without changing the public API CIDR allow-list. The runner has no ingress
rules; CodeBuild uses the existing NAT gateway for GitHub/AWS API egress.
CodeBuild charges accrue while runner jobs execute, and NAT charges continue
while the lab VPC exists.

The Terraform-created GitHub CodeConnections connection may be `PENDING`
until authorized through the AWS Developer Tools console. A connection with
`AVAILABLE` status does not by itself prove it is associated with the intended
GitHub App installation. Before enabling the webhook:

1. Open AWS Console -> Developer Tools -> Settings -> Connections in
   `eu-north-1`.
2. Verify that the connection was completed using the GitHub account or
   organization that owns the project repository and the intended AWS Connector
   for GitHub installation.
3. If an `AVAILABLE` connection was authorized with the wrong GitHub identity
   or token, do not try to relink it in place. Create a replacement connection
   through the console, select or install the AWS Connector for GitHub for this
   repository only, and accept its requested webhook permission. Keep the
   existing connection until the replacement is verified and the CodeBuild
   project has been migrated.
4. Confirm the selected connection reports `AVAILABLE`:

   ```powershell
   aws codeconnections get-connection `
     --connection-arn arn:aws:codeconnections:eu-north-1:237468938923:connection/256386ef-7853-4b33-8d62-584e58f11ca0 `
     --profile eks-project `
     --region eu-north-1
   ```

5. Set `enable_deploy_runner = true` in the local `terraform.tfvars` to create
   the CodeBuild project. If using a replacement connection, also set
   `deploy_runner_connection_arn` to its ARN. The webhook remains disabled by
   default; set `enable_deploy_runner_webhook = true` only after repository
   webhook permissions are confirmed, then review and apply the plan. The
   webhook is filtered to the exact workflow; the workflow itself only runs the
   deployment job on `main`.
6. Protect `main` and restrict GitHub environment `eks-lab` to `main` before
   running the workflow. The user chose no required environment reviewers;
   this is separate from the zero-approval PR choice and is a recorded
   deviation from the original review policy.

Keep the CodeBuild service role permissions limited to CloudWatch logs,
temporary VPC network-interface management, and this one GitHub connection.
The deployment workflow separately assumes its OIDC role for EKS and ECR
operations.

The current runner uses the AVAILABLE `new-connection-git` connection
(`arn:aws:codeconnections:eu-north-1:237468938923:connection/256386ef-7853-4b33-8d62-584e58f11ca0`).
Its GitHub webhook is active and scoped to the `Deploy lab release` workflow.
The account also has an AVAILABLE connection ending in
`1748d953-9156-41fd-bf89-14cf4c150a43`, but the live CodeBuild project does not
use it.
The `deploy_runner_connection_arn` Terraform output reports the connection
selected by the runner, which may differ from the Terraform-created connection
reported by `github_connection_arn`.

## Workload namespace bootstrap

Create the workload namespace with the cluster administrator identity before
deployment:

```powershell
kubectl apply -f infra/k8s/namespace.yaml
```

The deploy role does not create cluster-scoped namespaces. Its workflow
verifies this namespace exists and tells Helm not to render/manage it.

## Phase 5 publication and deployment status

PR #2 merged after all four required checks passed. The corrected OIDC trust
was applied from protected `main`. Publisher run
[#6](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/49860705346)
published tag `7079cd252535f34c10ac17d6ab11bd7767835df0` with digest
`sha256:7f91e2039cb316e9ed7d481f682143b765a438b9bede98b7e5bf31fb26cffbdc`.
Deployment
[run #1](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/49861097128)
used the VPC-connected CodeBuild runner. It confirmed the pre-created
`eks-platform-demo` namespace was `Active`, installed Helm release `phase2`
with `namespace.create=false`, and verified `deployment
phase2-eks-platform-sample successfully rolled out`, `availableReplicas: 1`,
and one pod in `1/1 Running` state. The API allow-list remains restricted to
`49.206.19.153/32`.

The user chose zero required PR approvals and no required environment reviewers;
both are recorded deviations from the original review policy. A controlled
rollback test on a temporary release restored its known-good image after an
intentionally failed upgrade; the active `phase2` release remained unchanged.
The infrastructure role was unpermissioned, and the node root volume was
encrypted as recorded in the Phase 4 evidence above; the lab is not
production-ready.

## Phase 8 operations

See the [Phase 8 runbook](../docs/phase8-operations.md) for upgrade,
state-version recovery, rebuild, approved teardown, residual-resource inventory,
and billing follow-up. Teardown, regional inventory, rebuild, and upgrade were
verified, along with an isolated state-version restore drill. Delayed billing
follow-up remains pending.
The guarded Phase 3 workflow does not support general upgrades or destroy
operations.
