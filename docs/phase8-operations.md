# Phase 8: upgrades, recovery, and cost-safe teardown

This runbook is for the disposable, stateless EKS lab, not a production
recovery plan. The lab was destroyed and rebuilt on 2026-12-21. The control
plane, node group, and kube-proxy upgrades and an isolated S3 state-version
restore drill were exercised. Terraform inspected the restored copy; live-state
versions remained unchanged at that time. The lab and state bucket were later
deleted as recorded below. Check current resource state before reusing these
procedures.

## Final teardown evidence: 2026-12-21

The owner approved deleting the lab, its ECR images, all state versions and
the bucket, and the two separately created GitHub connections. Terraform
destroyed 45 lab resources and a subsequent destroy plan showed no changes.
Three ECR image records were deleted before the repository. The two separate
connections were removed; the Terraform-managed connection was destroyed with
the lab. After inventory, 216 state and lock versions and delete markers were
deleted, followed by the five bootstrap resources, including the state bucket.
The bootstrap destroy plan then showed no changes.

Regional checks found no EKS clusters, active instances, EBS volumes, active
NAT gateways, Elastic IPs, load balancers, ECR repositories, network
interfaces, owned snapshots, log groups, backup vaults, CodeBuild projects, or
GitHub connections. The default VPC remains. The former node was terminated
and NAT gateway deleted. S3 bucket listing and the project IAM role check were
empty. The resource tagging API still listed some deleted resources; direct
service inventories above were used to check their current state.
The owner also approved deleting the lab budget alert; the Budgets API returned
no remaining budgets after deletion.

The state bucket and its recovery versions no longer exist. Rebuilding requires
a new bootstrap and reviewed configuration; previous state cannot be restored
from that bucket. Billing data can arrive later and must be reviewed after
teardown, starting on 2026-12-22.

## Isolated state-version restore drill: 2026-12-21

The owner approved an isolated drill in the versioned state bucket. Two
existing live-state versions were copied to a unique temporary key, and its
older version was copied back as a new current version. The restored copy's
SHA-256 checksum and size matched the earlier temporary version; the
intermediate version differed. The copies used S3-managed encryption.

Only the three versions created for the drill were deleted; the temporary key
had no remaining versions or delete markers. The live state version was
unchanged. A fresh Terraform plan reported no changes, and the application
health endpoints returned `ok` and `ready`.

The owner then approved an isolated Terraform inspection. The older version was
restored again on a temporary S3 key and downloaded to an access-restricted
directory outside OneDrive. Its SHA-256 checksum matched the restored S3 copy.
`terraform show -json` successfully interpreted the state using the installed
provider schemas and showed the expected `eks-platform-lab` cluster at its
historical 1.36 version and its node group. Sensitive state output was not
displayed. The local file and directory and the three temporary S3 versions were
removed; the live state version remained unchanged.

This verified S3 version restoration and Terraform inspection of an isolated
copy. No infrastructure or application data was restored.

## Upgrade evidence: 2026-12-21

The owner approved an in-place Terraform upgrade from Kubernetes 1.36 to 1.37.
The reviewed plan changed only the control plane; the apply completed with
one change and no additions or deletions. The cluster reported `ACTIVE` on
1.37, and a subsequent Terraform plan reported no changes. The node group
remained `ACTIVE` on 1.36 and its node was `Ready`. All three add-ons remained
`ACTIVE`; VPC CNI network policy was still enabled. The application rollout
was healthy, with `/healthz` returning `ok` and `/readyz` returning `ready`.

The owner separately approved a rolling managed node group update without
force. EKS reported update `5273c788-a04f-3247-9487-3edc3373bebc`
successful. The node group reported `ACTIVE` on 1.37, with desired size back
to one; the replacement node was `Ready` on `v1.37.3-eks-609cc31`.
The application rollout and both health endpoints passed again, all three
add-ons remained `ACTIVE`, and Terraform reported no changes.

The owner then approved the kube-proxy-only Terraform update from
`v1.36.0-eksbuild.71` to `v1.37.0-eksbuild.48`. The apply completed with one
change and no additions or deletions. The cluster, node group, and all three
add-ons reported `ACTIVE`; the kube-proxy rollout completed and Terraform
reported no changes. VPC CNI and CoreDNS remained on compatible versions.
The application health checks passed, same-namespace service traffic succeeded,
and cross-namespace traffic timed out as expected. The VPC CNI node agent
reported network policy enabled.

## Rebuild evidence: 2026-12-21

The owner approved rebuilding on EKS 1.36 so that a later 1.37 upgrade can be
exercised. The retained state was used; no previous state version was restored.
At rebuild time, the private, ignored `infra/envs/lab/terraform.tfvars` pinned
Kubernetes 1.36, VPC CNI `v1.23.3-eksbuild.2`, CoreDNS `v1.14.7-eksbuild.42`,
and kube-proxy `v1.36.0-eksbuild.71`. The Kubernetes and kube-proxy pins were
subsequently updated for the upgrade. Local overrides must be recreated
deliberately on another machine.

The first Terraform apply created the cluster and other infrastructure but
failed to create the CodeBuild project because the previous connection was
rejected. The owner authorized the new Terraform-managed GitHub connection.
An approved follow-up updated the runner role's connection and, after retrying
following IAM propagation, created the CodeBuild project and webhook. A fresh
Terraform plan then reported no changes.

At rebuild verification, the cluster and node group reported `ACTIVE`; one node
was `Ready` and its 20 GiB root volume was encrypted. The three managed add-ons
reported `ACTIVE`. The
workload namespace was recreated with restricted Pod Security labels.
[Image publication](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/50678125143)
and [deployment](https://github.com/hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform/actions/runs/50678328301)
succeeded. The deployment has one available replica using image tag
`d88b0179c09f0998e45161c0c46a459c803a27e4`; `/healthz` and `/readyz` returned
`ok` and `ready`. The local lab kubeconfig was refreshed for the new endpoint.
The cluster, NAT gateway, worker, and other running resources incur charges.

## Teardown evidence: 2026-12-21

The owner approved deleting the lab and its ECR images while retaining the
state bucket. Terraform applied the reviewed plan: 45 resources destroyed,
none added or changed. A subsequent destroy plan reported no objects needing
destruction. Eight ECR image records were removed before deleting the
repository. No load balancer or ingress was present before teardown.

The post-destroy `eu-north-1` inventory showed no EKS clusters, active NAT
gateways, Elastic IPs, load balancers, EBS volumes, owned snapshots, network
interfaces, ECR repositories, log groups, backup vaults, or CodeBuild projects.
The deleted NAT gateway and terminated instances were still visible in their
terminal states. The default VPC was retained. The encrypted, versioned state
bucket and two separately created GitHub connections were retained.

The existing budget was checked, but its latest update preceded teardown;
its figures are not a final post-teardown bill. Recheck Billing/Cost Explorer
after delayed usage is reported, starting on 2026-12-22. No additional
resources were deleted during inventory.

The last recorded lab account is `237468938923`, region `eu-north-1`, cluster
`eks-platform-lab`, and CLI profile `eks-project`. These are historical
identifiers, not proof of the current live state. Confirm them before every
operation. The owner must explicitly approve the maintenance window, expected
outage and cost, target resources, and any deletion. Use an authorized human
operator with reviewed permissions; when provisioned, the GitHub infrastructure
role normally has no standing permissions. Do not grant broad access or run destructive
commands merely to complete this checklist.

## Preparation and baseline

From the repository root, confirm the account, role, region, and connectivity:

```powershell
aws sts get-caller-identity --profile eks-project
aws eks describe-cluster --name eks-platform-lab --profile eks-project --region eu-north-1
kubectl --kubeconfig .\eks-platform-lab.kubeconfig get nodes
kubectl --kubeconfig .\eks-platform-lab.kubeconfig get pods -A
helm --kubeconfig .\eks-platform-lab.kubeconfig -n eks-platform-demo list
```

Stop if the identity, account, cluster, region, access, or ownership is
unexpected. Record the date, operator, current Terraform revision and
configuration, state bucket/key/version, cluster and node versions, add-on
versions, Helm release/chart and immutable image digest, and resource inventory.
Keep sensitive state and outputs out of Git and public evidence. Verify the
latest backup/state version and its permissions before relying on it.

The sample has no persistent application data or database. Helm rollback and
rebuild restore the stateless deployment, not data. Before adding persistence,
agree on data ownership, recovery point/time objectives, encryption, backup
location and retention, access controls, a tested restore, and a cleanup policy.
The initial release provides no application-data backup or restore guarantee.

## Upgrade the disposable lab

1. Agree on a maintenance window and outage tolerance. The single-node lab can
   be unavailable while nodes are replaced. Check current
   [EKS upgrade guidance](https://docs.aws.amazon.com/eks/latest/userguide/update-cluster.html),
   support dates, upgrade insights, deprecated APIs, subnet IP headroom, node
   and client version skew, capacity, and compatibility of workloads, charts,
   controllers and add-ons. Fix blocking issues before proceeding.
2. Record the current versions and select the **next supported minor version**.
   Upgrade one minor version at a time; do not assume the versions pinned in
   this repository are still supported. Ensure managed nodes meet the current
   EKS pre-upgrade requirements. Use
   `aws eks describe-addon-versions --kubernetes-version <target-version> --profile eks-project --region eu-north-1`
   to check VPC CNI, CoreDNS, and kube-proxy builds. Check any other installed
   add-ons and preserve the VPC CNI network-policy configuration.
3. Change the reviewed Terraform version/add-on inputs in
   `infra/envs/lab`, as appropriate. Plan and review the control-plane, node
   and add-on changes and their ordering; do not apply a combined plan that
   could upgrade nodes or incompatible add-ons before the control plane.
   Stage separate reviewed changes if necessary. The existing
   `terraform-lab.yml` workflow only accepts its specific Phase 3 replacement
   plan; it is **not** a general upgrade or destroy workflow.
4. With separate approval, upgrade the control plane, wait for it to be
   `ACTIVE`, then update managed nodes, compatible cluster applications and
   EKS add-ons following the current AWS guidance. Re-plan between stages and
   keep Terraform configuration and remote state consistent with actual
   changes. Do not force an upgrade past unresolved compatibility issues.
5. Verify the control plane and node versions, add-on health, `Ready` nodes,
   pod readiness, DNS and intended network policies. Check the `phase2` Helm
   release, rollout, and `/healthz` and `/readyz` via the documented
   port-forward in the [demo guide](./project-functionality-demo-guide.md).
   Record results, versions, deviations, and remaining charges.

If an upgrade fails, stop and retain diagnostic events; do not blindly retry,
force changes, or assume a downgrade is available. AWS documents a
[conditional control-plane rollback](https://docs.aws.amazon.com/eks/latest/userguide/rollback-cluster.html)
within seven days of an eligible in-place upgrade. Eligibility, version skew,
nodes, and add-ons must be checked separately; it does not restore application
data. Follow current AWS guidance and obtain approval, or rebuild the
disposable lab from reviewed configuration and a known-good image. Reconcile
Terraform after any separately performed recovery.

## Terraform state recovery and rebuild

The lab backend uses the versioned S3 bucket
`eks-platform-state-237468938923`, key
`aws-kubernetes-platform/lab/terraform.tfstate`, and S3 locking. Bootstrap is
separate from the lab; preserve its state and the lab backend configuration
securely. The lab backend must remain available until infrastructure and
residual resources are accounted for.

1. Stop all Terraform and deployment activity. Check that no operation holds
   the lock. Never remove a lock or force-unlock unless it is confirmed stale
   and no operation is active.
2. Verify account, region, bucket, key, versioning, and access. Inspect versions
   with `aws s3api list-object-versions --bucket eks-platform-state-237468938923 --prefix aws-kubernetes-platform/lab/terraform.tfstate --profile eks-project --region eu-north-1`.
   The prefix can include the lock object: identify the **exact** state key
   and desired version, not a similarly named object or delete marker.
3. Securely preserve the current state and relevant version IDs. Obtain owner
   approval. Following the
   [S3 version restoration guidance](https://docs.aws.amazon.com/AmazonS3/latest/userguide/RestoringPreviousVersions.html),
   copy the explicitly selected previous object version to the same key as a
   new current version; do not delete newer versions as a shortcut. Keep local
   state copies private and remove temporary copies only under the approved
   retention policy.
4. Reinitialize against the intended backend if needed, inspect state and live
   resources, and make a fresh, reviewed Terraform plan. A restored older state
   can omit or misrepresent resources created or deleted later. Reconcile
   drift, imports, and dependencies deliberately before any apply or destroy.

State is Terraform metadata: restoring it does **not** recreate deleted AWS
resources, Kubernetes objects, or application data. To rebuild, verify that
the state accurately represents the remaining infrastructure, review cost and
inputs, then apply a fresh approved plan from `infra/envs/lab` following the
[infrastructure setup](../infra/README.md). Recreate the namespace and deploy
a known-good immutable image using the protected delivery path in the
[demo guide](./project-functionality-demo-guide.md). Verify readiness,
networking, and access. A destroyed
ECR repository may require republishing the image, and a CodeConnections
connection may require authorization again. Bootstrap the backend only if it
was intentionally removed and recovery has been assessed; do not replace an
existing bucket or assume the old state is recoverable.

## Cost-safe teardown

Scaling worker nodes down is not a full stop: EKS, NAT, public IPv4, storage,
and other services can still charge. The baseline minimum is one node;
changing scaling is a separate reviewed exercise and may disrupt the service.
Destroying the lab environment is the cost-reduction path when it is no longer
needed. It is destructive and does not automatically delete the separate
bootstrap state bucket or resources outside Terraform.

1. Agree exactly what to delete or retain, who is authorized, the outage
   window, and how to preserve state and any required image or evidence.
   Confirm the preparation checks above and do not proceed on an unclear
   account or plan. Stop deployments and optional exercises. If the Phase 7
   stack is installed, follow its [cleanup runbook](./phase7-observability.md);
   that script also changes node-group scaling, so review it before running.
2. While the cluster and its controllers still exist, inspect services and
   ingresses using `kubectl --kubeconfig .\eks-platform-lab.kubeconfig get svc,ingress -A`.
   Remove only approved externally provisioned resources through their
   Kubernetes owners and wait for associated load balancers to disappear.
   Check for any other externally managed resources. The baseline uses
   ClusterIP and no public load balancer, but exercises may have changed it.
3. The Terraform ECR repository has `force_delete = false`. Inventory its
   images and obtain a specific retention/deletion decision. If images must be
   kept, arrange a verified copy outside the repository before deletion.
   Deleting images is a separate destructive operation and may be necessary
   before Terraform can delete a nonempty repository; do not silently empty
   it. Account for the Terraform-created and any separately created GitHub
   connections.
4. From `infra/envs/lab`, initialize the **existing** backend using the
   private `backend.hcl` described in the
   [infrastructure setup](../infra/README.md), then run
   `terraform plan -destroy -out=phase8-destroy.tfplan`. Review the complete
   plan, dependencies, state, retained items, account, and costs. The plan file
   may contain sensitive data; keep it private and out of Git. After explicit
   approval, execute the reviewed plan with
   `terraform apply phase8-destroy.tfplan`. If it fails or the plan becomes
   stale, inspect the cause and create a fresh plan; do not manually delete
   Terraform-managed resources to bypass errors without reconciling state.
5. Confirm the destroy completed and run a fresh `terraform plan -destroy`
   to check for unexpected remaining managed resources. A normal plan would
   instead propose recreating resources still defined in configuration. Keep
   the backend, its versions,
   and bootstrap state until the inventory and recovery/retention decisions
   are complete. Remove a private plan file only after it is no longer needed.

## Post-destroy inventory and cost review

Inspect the account and `eu-north-1` even if Terraform reports success. Check
other regions where project resources were intentionally created. The
following commands are **read-only**, may show unrelated resources, and do
not prove ownership; investigate tags, VPC/cluster associations, and creation
history before deciding anything. A failed or unauthorized command is not an
empty inventory. Use paginated CLI defaults; also inspect relevant consoles:

```powershell
aws eks list-clusters --profile eks-project --region eu-north-1
aws ec2 describe-nat-gateways --profile eks-project --region eu-north-1
aws elbv2 describe-load-balancers --profile eks-project --region eu-north-1
aws elb describe-load-balancers --profile eks-project --region eu-north-1
aws ec2 describe-addresses --profile eks-project --region eu-north-1
aws ec2 describe-instances --profile eks-project --region eu-north-1
aws ec2 describe-volumes --profile eks-project --region eu-north-1
aws ec2 describe-snapshots --owner-ids self --profile eks-project --region eu-north-1
aws logs describe-log-groups --profile eks-project --region eu-north-1
aws ecr describe-repositories --profile eks-project --region eu-north-1
aws backup list-backup-vaults --profile eks-project --region eu-north-1
aws s3api list-object-versions --bucket eks-platform-state-237468938923 --profile eks-project --region eu-north-1
```

Inspect images in relevant remaining ECR repositories, backup recovery points
in relevant vaults, S3 object versions/delete markers, CloudWatch retention,
and public IPv4 addresses associated with services as well as Elastic IPs.
Also check VPCs, ENIs, CodeBuild, connections, and any exercise-created
monitoring or storage. Some deleted resources may remain visible in transitional
states. Retain the state bucket and versions deliberately unless their
separate deletion is specifically approved after recovery needs are met.
Remove only identified resources with explicit approval; do not run
account-wide cleanup or delete another workload's assets.

Record inventory time, account/regions, checked categories, retained resource
IDs and reasons, approved deletions, failures, operator, and follow-up date.
Review Billing/Cost Explorer by service and region after teardown and again
after delayed usage appears. The last historical estimate was about USD 127.67
for 730 hours of one cluster, one node, NAT, public IPv4, and 20 GiB gp3,
excluding data transfer, ECR, S3 versions, logs, and other usage; it is not a
current bill or a spending cap. Recheck current prices and actual billing.
Phase 8 passes only after teardown, inventory, retained-resource decisions,
and billing follow-up are actually verified and recorded in
[evaluation criteria](../eval.md).
