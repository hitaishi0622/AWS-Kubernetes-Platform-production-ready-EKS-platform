# Project Functionality Demonstration Guide

## Purpose

Use this guide to demonstrate the AWS Kubernetes platform to a colleague,
friend, recruiter, instructor, or technical reviewer. It focuses on capabilities
that are live and currently verifiable, not intended features.

The live baseline is:

- AWS account: `237468938923`
- Region: `eu-north-1`
- Cluster: `eks-platform-lab`
- Kubernetes: `1.37`
- Node group: `eks-platform-lab-nodes-encrypted`
- Namespace: `eks-platform-demo`
- Helm release: `phase2`
- Live sample image:
  `0f0968d294fb64283814655504100341d4a2e428`
- Full repository:
  `hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform`

## Before the demonstration

Use PowerShell from the repository root.

```powershell
Set-Location "C:\Users\pc\OneDrive\Desktop\AWS Kubernetes Platform production-ready EKS platform"
aws sso login --profile eks-project
aws sts get-caller-identity --profile eks-project
kubectl --kubeconfig .\eks-platform-lab.kubeconfig get nodes
```

Expected result:

- AWS identity is the `eks-project` administrator profile in account
  `237468938923`.
- The EKS node is `Ready`.
- The cluster is in `eu-north-1`.

Keep the browser or terminal window visible during the demo. Port-forward
sessions use only local ports and do not expose the service to the internet.

## Demo 1: Show the live AWS and Kubernetes architecture

### Demonstrate

```powershell
aws eks describe-cluster `
  --profile eks-project `
  --region eu-north-1 `
  --name eks-platform-lab `
  --query "cluster.{Name:name,Status:status,Version:version,PrivateEndpoint:resourcesVpcConfig.endpointPrivateAccess,PublicEndpoint:resourcesVpcConfig.endpointPublicAccess,PublicCIDRs:resourcesVpcConfig.publicAccessCidrs}" `
  --output table
```

```powershell
aws eks list-nodegroups `
  --profile eks-project `
  --region eu-north-1 `
  --cluster-name eks-platform-lab `
  --output table
```

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig get nodes -o wide
kubectl --kubeconfig .\eks-platform-lab.kubeconfig get all -n eks-platform-demo
```

### Explain

Amazon EKS manages the Kubernetes control plane. Terraform created the VPC,
subnets, cluster, node group, ECR, IAM roles, and supporting resources.

Workers are private. The cluster API is not open to the entire internet; its
public access list is restricted to the approved operator CIDR. The lab also
supports private endpoint access.

The sample deployment is intentionally small: one replica, bounded CPU/memory,
an internal ClusterIP Service, and no public load balancer.

## Demo 2: Show the stateless application

### Demonstrate

Open a local port-forward:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n eks-platform-demo `
  port-forward deployment/phase2-eks-platform-sample 8080:8080
```

In another PowerShell window:

```powershell
Invoke-RestMethod http://127.0.0.1:8080/
Invoke-RestMethod http://127.0.0.1:8080/healthz
Invoke-RestMethod http://127.0.0.1:8080/readyz
```

### Explain

The app has separate liveness, readiness, and root responses:

- `/` returns service identity and running status.
- `/healthz` confirms the process can answer requests.
- `/readyz` confirms the pod considers itself ready.

The app is stateless. It stores no database records and makes no AWS API calls.
The `/readyz` response does not depend on external services.

Stop the port-forward with `Ctrl+C`.

## Demo 2A: Show the interactive counter website

### Demonstrate

The live application is now a browser-based counter website. Open a local
port-forward:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n eks-platform-demo `
  port-forward deployment/phase2-eks-platform-sample 8080:8080
```

Open `http://127.0.0.1:8080` in a browser.

Demonstrate:

1. The page loads with the title `Counter`.
2. The initial value is `0` for a browser that has no saved value.
3. Click **Increment** several times.
4. The visible counter increases.
5. Refresh the browser.
6. The count remains because the browser stores it in `localStorage`.
7. Click **Reset**.
8. The count returns to `0`.

Verify the website assets and API endpoints in another PowerShell window:

```powershell
Invoke-WebRequest http://127.0.0.1:8080/
Invoke-WebRequest http://127.0.0.1:8080/styles.css
Invoke-WebRequest http://127.0.0.1:8080/app.js
Invoke-RestMethod http://127.0.0.1:8080/healthz
Invoke-RestMethod http://127.0.0.1:8080/readyz
```

Verify the live image and pod:

# This command displays the container image currently configured in the Helm-managed Kubernetes Deployment.

# It:
# Uses the kubeconfig file to authenticate to eks-platform-lab.
# Targets namespace eks-platform-demo.
# Gets the phase2-eks-platform-sample Deployment.
# Selects the first container in the pod template.
# Prints only its .spec.template.spec.containers[0].image field.

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n eks-platform-demo get deployment phase2-eks-platform-sample `
  -o jsonpath="{.spec.template.spec.containers[0].image}"

kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n eks-platform-demo get pods
```

Stop the port-forward with `Ctrl+C`.

### Explain

The root route now serves HTML from [app/index.html](/C:/Users/pc/OneDrive/Desktop/AWS%20Kubernetes%20Platform%20production-ready%20EKS%20platform/app/index.html).
The browser loads [app/styles.css](/C:/Users/pc/OneDrive/Desktop/AWS%20Kubernetes%20Platform%20production-ready%20EKS%20platform/app/styles.css)
and [app/app.js](/C:/Users/pc/OneDrive/Desktop/AWS%20Kubernetes%20Platform%20production-ready%20EKS%20platform/app/app.js).

The counter is intentionally browser-side state:

- Increment updates the JavaScript variable.
- Reset sets the variable to `0`.
- `localStorage` retains the value across browser refreshes.
- The Kubernetes pod is not responsible for the count.
- Pod restarts do not erase the browser's saved count.

The server still serves:

- `/` as the counter website.
- `/styles.css` as the stylesheet.
- `/app.js` as the browser JavaScript.
- `/healthz` as liveness.
- `/readyz` as readiness.

This is a stateless server example. The displayed count is persisted in the
browser, not in the Python pod or a database.

The website was implemented through the normal project delivery path:

1. Added files to a feature branch.
2. Updated Python HTTP static-file handling.
3. Added browser and static-asset tests.
4. Passed the required PR checks.
5. Published an immutable commit-SHA image to ECR.
6. Deployed the image through Helm.
7. Verified the pod and health endpoints.

## Demo 3: Show Helm packaging

### Demonstrate

```powershell
helm lint chart --values chart/values.yaml
helm template phase2 chart `
  --namespace eks-platform-demo `
  --values chart/values.yaml |
  Select-String "kind: (Deployment|Service|NetworkPolicy|ServiceAccount)"
```

explanation:
This output means Helm rendered the chart successfully and confirmed the Kubernetes resource kinds it found.

Linting chart: Helm parsed and checked the chart structure.
Chart.yaml: icon is recommended: advisory only; no icon is configured.
1 chart(s) linted, 0 chart(s) failed: lint passed.
The rendered resources are:

3 NetworkPolicies
Default-deny ingress/egress.
Same-namespace service traffic.
DNS/egress allowance.
1 ServiceAccount
Identity assigned to the application pod.
1 Service
Internal ClusterIP for port 8080.
1 Deployment
Defines pods, image, probes, security, and resource limits.

### Explain

Helm is used instead of applying scattered raw manifests. It centralizes:

- Namespace and service account selection.
- Image repository/tag.
- Replica count.
- Resource requests and limits.
- Probes.
- Security context.
- Service type.
- NetworkPolicies.

The active release is `phase2`. An immutable commit SHA is preferred over a
mutable `latest` image tag.

## Demo 4: Show pod security

### Demonstrate

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n eks-platform-demo `
  get pod,serviceaccount,deployment -o wide

kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n eks-platform-demo `
  get pod -l app.kubernetes.io/instance=phase2 `
  -o jsonpath="{range .items[0].spec.containers[0]}{.securityContext}{'\n'}{end}"

kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  get namespace eks-platform-demo `
  -o jsonpath="{.metadata.labels}"
```

### Explain

The workload runs:

- As a non-root UID/GID.
- With RuntimeDefault seccomp.
- With privilege escalation disabled.
- With all Linux capabilities dropped.
- With a read-only root filesystem.
- With the service-account token not mounted.

The namespace uses restricted Pod Security Admission labels. This is a hardening
baseline, not proof of every production security requirement.

## Demo 5: Show network isolation

### Demonstrate

Create a temporary test pod inside the sample namespace:

```powershell
@"
apiVersion: v1
kind: Pod
metadata:
  name: demo-same-namespace
  namespace: eks-platform-demo
spec:
  restartPolicy: Never
  automountServiceAccountToken: false
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
    seccompProfile:
      type: RuntimeDefault
  containers:
  - name: test
    image: 237468938923.dkr.ecr.eu-north-1.amazonaws.com/eks-platform-sample:7079cd252535f34c10ac17d6ab11bd7767835df0
    command: ["python", "-c", "import time; time.sleep(300)"]
    securityContext:
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
      capabilities:
        drop: ["ALL"]
"@ | kubectl --kubeconfig .\eks-platform-lab.kubeconfig apply -f -

kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n eks-platform-demo wait pod/demo-same-namespace `
  --for=condition=Ready --timeout=5m
```

Test same-namespace service access:

```powershell
$serviceIP = kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n eks-platform-demo get service phase2-eks-platform-sample `
  -o jsonpath="{.spec.clusterIP}"

kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n eks-platform-demo exec demo-same-namespace -- `
  python -c "import urllib.request; print(urllib.request.urlopen('http://${serviceIP}:8080/healthz', timeout=5).read().decode())"
```

Create a pod in `default` and test cross-namespace denial:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n default run demo-cross-namespace `
  --image=curlimages/curl:8.12.1 `
  --restart=Never `
  --command -- sh -c "sleep 300"

kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n default wait pod/demo-cross-namespace --for=condition=Ready --timeout=5m

kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n default exec demo-cross-namespace -- `
  curl --max-time 3 -sS "http://${serviceIP}:8080/healthz"
```

The cross-namespace command should time out.

Clean temporary pods:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig -n eks-platform-demo delete pod demo-same-namespace
kubectl --kubeconfig .\eks-platform-lab.kubeconfig -n default delete pod demo-cross-namespace
```

### Explain

The VPC CNI enforces Kubernetes NetworkPolicies:

- Default-deny ingress and egress blocks unapproved traffic.
- Same-namespace pods can reach TCP `8080` in the sample namespace.
- Pods in `default` cannot reach the sample through the Service.
- External egress is denied by the sample pod policy.

The network policy is enforced only because the VPC CNI network-policy agent
is enabled in the live add-on.

## Demo 6: Show resource usage and node encryption

### Demonstrate - Need to use the updated node

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig top nodes
kubectl --kubeconfig .\eks-platform-lab.kubeconfig top pods -n eks-platform-demo

$providerId = kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  get nodes -o jsonpath="{.items[0].spec.providerID}"
$instanceId = $providerId.Split("/")[-1]

aws ec2 describe-volumes `
  --profile eks-project `
  --region eu-north-1 `
  --filters Name=attachment.instance-id,Values=$instanceId `
  --query "Volumes[].{VolumeId:VolumeId,Encrypted:Encrypted,Size:Size,State:State}" `
  --output table
```

The instance ID is discovered from the live Kubernetes node, so this command
does not depend on a previously recorded instance ID.

### Explain

The resource requests and limits are visible on the pod and nodes.

Metrics Server was installed temporarily for the Phase 7 observability
exercise and removed during cleanup. Therefore `kubectl top` may return
`Metrics API not available` unless the temporary observability exercise is
rerun with `.\scripts\phase7-observe.ps1`. This is intentional: the project
does not leave observability components or Metrics Server running indefinitely.

The encrypted replacement node group uses an encrypted launch template and
encrypted 20 GiB gp3 root volume.

## Demo 7: Show immutable image delivery

### Demonstrate

```powershell
aws ecr describe-images `
  --profile eks-project `
  --region eu-north-1 `
  --repository-name eks-platform-sample `
  --image-ids imageTag=7079cd252535f34c10ac17d6ab11bd7767835df0 `
  --query "imageDetails[0].{Tag:imageTags[0],Digest:imageDigest,Tags:imageTags}" `
  --output table

kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n eks-platform-demo get deployment phase2-eks-platform-sample `
  -o jsonpath="{.spec.template.spec.containers[0].image}"
```

### Explain

The application deployment uses an immutable commit-SHA image tag. ECR proves
the exact tag exists and Helm proves that the deployment uses it.

GitHub Actions validates the source and image in separate environments:

- PR checks never receive AWS credentials.
- Publishing and deployment assume separate OIDC roles.
- No static AWS keys are stored in GitHub secrets.

## Demo 8: Show protected GitHub CI/CD

### Demonstrate

Open in GitHub:

- Pull requests.
- Required checks:
  App tests.
  Container build.
  Helm lint and render.
  Terraform format and validate.
- Branch protection for `main`.
- `eks-publish` and `eks-lab` environments.
- Deployment run history.

Then run locally:

```powershell
python -m unittest discover -s app/tests -v
helm lint chart --values chart/values.yaml
terraform fmt -check -recursive
terraform -chdir=infra/envs/lab validate
```

### Explain

#### Branch protection

The `main` branch is protected. A change must arrive through a pull request
and pass the repository's required status checks. The project does not allow
bypass, force-push, or deletion of `main`.

Zero PR approvals are required in this personal lab, but branch protection
still requires PRs and passing checks. This is a deliberate project choice,
not the same as no review controls.

The four required checks are:

- **App tests:** runs the Python HTTP and unit tests.
- **Container build:** builds the image with Buildx without publishing it.
- **Helm lint and render:** validates the chart and renders the expected
  Kubernetes manifests.
- **Terraform format and validate:** checks Terraform formatting and validates
  both the bootstrap and lab configurations.

View them in GitHub under
**Settings > Branches > main branch protection rule**.

#### Pull-request flow

The normal flow is:

```text
Feature branch
  -> Pull request
  -> Required checks
  -> Merge to protected main
```

Pull-request workflows have only `contents: read` permission. They do not
configure AWS credentials, assume an IAM role, publish an image, or apply
Terraform.

This is the key separation: PR validation proves that the code, chart, and
infrastructure configuration are valid, but it does not provide deployment
access.

#### GitHub OIDC

OIDC lets GitHub Actions exchange a short-lived workflow identity for AWS
credentials. The workflow does not store AWS access keys in GitHub secrets.

The IAM trust is restricted to this repository and an exact GitHub
repository/environment subject. The audience is `sts.amazonaws.com`.

The project uses separate roles:

- `eks-platform-lab-image-publish` for ECR publishing.
- `eks-platform-lab-cluster-deploy` for namespace-scoped Helm deployment.
- `eks-platform-lab-infrastructure` for guarded infrastructure operations.

The publisher role cannot deploy Helm. The deployment role cannot publish
arbitrary images. The infrastructure role has no standing temporary policy
outside an approved infrastructure exercise.

#### `eks-publish` environment

The `eks-publish` GitHub environment wraps the image-publishing workflow.

See it in GitHub under **Settings > Environments > eks-publish**.

The workflow:

1. Runs only from approved `main` dispatch or push conditions.
2. Checks out `main`.
3. Builds the container image.
4. Assumes the image-publish OIDC role.
5. Tags the image with the full commit SHA.
6. Pushes it to ECR `eks-platform-sample`.
7. Verifies the immutable tag exists in ECR.

The environment restriction is a GitHub deployment guard, while the IAM role
trust and policy limit what AWS operations are allowed.

#### `eks-lab` environment

The `eks-lab` GitHub environment wraps the Helm deployment workflow.

See it in GitHub under **Settings > Environments > eks-lab**.

The workflow requires an immutable image tag as input. It then:

1. Confirms the repository and ref are `main`.
2. Assumes the cluster-deploy OIDC role.
3. Verifies the ECR image exists.
4. Updates the kubeconfig using EKS.
5. Labels the existing `eks-platform-demo` namespace for restricted Pod
   Security Admission; this namespace action is administrator-managed.
6. Runs Helm upgrade/install for release `phase2`.
7. Waits for rollout and verifies pod readiness.
8. Verifies NetworkPolicies and the sample's security settings.
9. Runs a temporary same-namespace network test.
10. Removes the temporary test pod.

The deploy role has namespace-scoped edit access. It is not a cluster
administrator.

#### `eks-infra` environment

The `eks-infra` environment wraps the guarded Terraform workflow.

See it in GitHub under **Settings > Environments > eks-infra**.

It:

1. Runs only from protected `main`.
2. Assumes the infrastructure OIDC role.
3. Initializes remote S3 state.
4. Creates a fresh plan.
5. Stops unless the plan contains only approved resource changes.
6. Applies the plan only when the exact-change guard passes.
7. Deletes local plan/plan JSON files after the run.

The Terraform role can receive only a temporary, plan-specific inline policy
for an approved exercise. It must not modify IAM trust policies or its own
permissions.

#### Deployment run history

Open **Actions** in GitHub to show completed and failed runs.

Useful demonstrations:

- **Pull request checks:** verifies the feature branch passed all required
  checks.
- **Publish immutable image:** shows the exact commit-SHA image publication.
- **Deploy lab release:** shows OIDC, ECR verification, Helm rollout, and
  readiness evidence.
- **Terraform lab apply:** shows a fresh plan guard and infrastructure apply
  only from protected `main`.

For this project, environment restrictions are currently `main`-only and
environment reviewers are not required. This is a deliberate personal-lab
choice: PR checks and protected branch rules remain required.

## Demo 9: Show Helm rollback

### Demonstrate

Use a separate namespace and an isolated temporary Helm release, not the active
`phase2` release:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  create namespace demo-rollback

kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  label namespace demo-rollback `
  pod-security.kubernetes.io/enforce=restricted `
  pod-security.kubernetes.io/enforce-version=latest `
  pod-security.kubernetes.io/audit=restricted `
  pod-security.kubernetes.io/audit-version=latest `
  pod-security.kubernetes.io/warn=restricted `
  pod-security.kubernetes.io/warn-version=latest `
  --overwrite

helm --kubeconfig .\eks-platform-lab.kubeconfig `
  upgrade --install demo-rollback chart `
  --namespace demo-rollback `
  --set namespace.name=demo-rollback `
  --set namespace.create=false `
  --set "image.repository=237468938923.dkr.ecr.eu-north-1.amazonaws.com/eks-platform-sample" `
  --set "image.tag=7079cd252535f34c10ac17d6ab11bd7767835df0" `
  --wait

#  demonstration of a failed upgrade: push this to show a failure upgrade and it will rollback to the old version that we recently installed

helm --kubeconfig .\eks-platform-lab.kubeconfig `
  upgrade demo-rollback chart `
  --namespace demo-rollback `
  --set namespace.name=demo-rollback `
  --set namespace.create=false `
  --set "image.repository=237468938923.dkr.ecr.eu-north-1.amazonaws.com/eks-platform-sample" `
  --set "image.tag=demo-rollback-missing" `
  --wait `
  --timeout 2m `
  --rollback-on-failure
# the above command will fail...after that run the below command to show the roolback to good version

helm --kubeconfig .\eks-platform-lab.kubeconfig `
  -n demo-rollback history demo-rollback

# Use the below commands for cleanup

helm --kubeconfig .\eks-platform-lab.kubeconfig `
  uninstall demo-rollback --namespace demo-rollback

kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  delete namespace demo-rollback --wait=true --timeout=2m
```

### Explain

Helm tracks release revisions and restores a known-good chart/image
combination. The separate namespace prevents ownership conflicts with the
existing `phase2` release and keeps the ServiceAccount, NetworkPolicies,
Deployment, and Service separate.

The exercised rollback behavior is separate from infrastructure teardown.

## Demo 10: Show live observability temporarily

### Demonstrate

This is a temporary exercise and is not left running.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File ".\scripts\phase7-observe.ps1"
```

Open Prometheus and Grafana using the command lines printed by the script.
Run each port-forward from PowerShell, without Bash `export` syntax:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n phase7-observability `
  port-forward svc/phase7-prometheus-server 9090:80
```

For Grafana:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n phase7-observability `
  port-forward svc/phase7-grafana 3000:80
```

Open the local URLs in a browser:

- Prometheus: `http://127.0.0.1:9090`
- Grafana: `http://127.0.0.1:3000`
- Alertmanager: `http://127.0.0.1:9093`

For the Alertmanager port-forward:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n phase7-observability `
  port-forward svc/phase7-alertmanager 9093:9093
```

Prometheus verifies:

- Ready sample pod count.
- Container CPU.
- Container working-set memory.
- Container restart count.
- Node metrics.

Use Prometheus **Status > Targets** to verify that scrapes are working. The
Kubernetes API, node/cAdvisor, kube-state-metrics, CoreDNS, and Prometheus
targets should report `UP`.

Useful Prometheus queries:

```promql
up
```

Ready sample pods:

```promql
sum(kube_pod_status_ready{namespace="eks-platform-demo",pod=~"phase2-eks-platform-sample.*",condition="true"})
```

Sample container CPU usage in cores:

```promql
sum(rate(container_cpu_usage_seconds_total{namespace="eks-platform-demo",pod=~"phase2-eks-platform-sample.*",container!="",container!="POD"}[5m]))
```

Sample container working-set memory in bytes:

```promql
sum(container_memory_working_set_bytes{namespace="eks-platform-demo",pod=~"phase2-eks-platform-sample.*",container!="",container!="POD"})
```

Use **Table** for the current value and **Graph** for a time-series view.
`container_cpu_usage_seconds_total` is a cumulative counter; `rate(...)`
converts it to CPU usage per second.

Open **Status > Configuration** to see the active scrape configuration.
Open **Status > Runtime & Build Information** for server runtime details.
Open **Alerts** to inspect configured rules and their inactive/pending/firing
state.

Use Alertmanager at `http://127.0.0.1:9093`:

- **Alerts** shows active alert groups.
- **Silences** creates temporary notification suppressions.
- **Status** shows routing configuration and cluster readiness.
- **New Silence** suppresses matching alerts without deleting or fixing them.

Run the deterministic alert test:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File ".\scripts\phase7-test-alert.ps1"
```

Then open Alertmanager **Alerts** and refresh. The test sends
`Phase7SampleUnavailable` to the temporary `phase7-webhook` receiver.

Verify webhook delivery:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n phase7-observability `
  exec deployment/phase7-alert-webhook `
  -- cat /tmp/alerts.log
```

Test Alertmanager delivery:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File ".\scripts\phase7-test-alert.ps1"
```

Clean up:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File ".\scripts\phase7-cleanup.ps1"
```

In Grafana:

1. Open `http://127.0.0.1:3000`.
2. Sign in with `admin` and the generated password printed by the setup
   script. If that output was missed, retrieve and decode the password in
   PowerShell:

```powershell
$encodedPassword = kubectl --kubeconfig .\eks-platform-lab.kubeconfig `
  -n phase7-observability `
  get secret phase7-grafana-admin `
  -o jsonpath="{.data.admin-password}"
[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($encodedPassword))
```

Do not pipe the value to `base64 --decode`; that is a Unix utility and is not
available in Windows PowerShell by default.

3. Open **Dashboards**.
4. Select **Phase 7 - EKS Sample**.
5. Confirm the datasource is `Prometheus` and its URL is
   `http://phase7-prometheus-server.phase7-observability.svc:80`.
6. Read the ready-pod, CPU, memory, and restart panels.
7. Change the dashboard time range to verify that each panel has live data.

If Grafana asks for a datasource:

- Type: `Prometheus`
- Access: `Server`
- URL: `http://phase7-prometheus-server.phase7-observability.svc:80`

### Explain

The observability stack is not a permanent AWS CloudWatch setup. It is an
ephemeral in-cluster exercise with:

- 6-hour Prometheus retention.
- EmptyDir/no persistent Grafana storage.
- Local port-forward access.
- Temporary node scaling to fit the one-node lab.
- Automated cleanup.

The dashboard proves metrics visibility; the unique webhook delivery proves
alert routing.

## Demo 11: Show infrastructure as code

### Demonstrate

```powershell
terraform -chdir=infra/envs/lab fmt -check
terraform -chdir=infra/envs/lab validate
terraform -chdir=infra/envs/lab plan
```

Do not apply while demonstrating if no infrastructure change is intended.

### Explain

Terraform manages:

- S3 remote state.
- VPC and subnets.
- EKS and managed node group.
- VPC CNI and network policy configuration.
- ECR.
- IAM roles and OIDC trust.
- Deployment runner infrastructure.

The infrastructure plan is guarded before apply. The node replacement is not
run repeatedly as a demo unless a separate approved exercise is intended.

## Demo 12: Show encrypted node replacement evidence

### Demonstrate

```powershell
aws eks describe-nodegroup `
  --profile eks-project `
  --region eu-north-1 `
  --cluster-name eks-platform-lab `
  --nodegroup-name eks-platform-lab-nodes-encrypted `
  --query "nodegroup.{Status:status,Desired:scalingConfig.desiredSize,Min:minSize,Max:maxSize}" `
  --output table

aws ec2 describe-volumes `
  --profile eks-project `
  --region eu-north-1 `
  --filters Name=tag:eks:nodegroup-name,Values=eks-platform-lab-nodes-encrypted `
  --query "Volumes[].{VolumeId:VolumeId,Encrypted:Encrypted,Size:Size,State:State}" `
  --output table
```

### Explain

The old unencrypted node group was replaced by
`eks-platform-lab-nodes-encrypted`. The replacement group has an encrypted
launch-template root volume and bounded `1/1/2` capacity.

The old node group is gone.

## Demo 13: Show the rollback exercise

### Demonstrate

Use the existing isolated evidence or repeat a temporary Helm release in the
`demo-rollback` namespace:

```powershell
helm --kubeconfig .\eks-platform-lab.kubeconfig `
  -n demo-rollback history demo-rollback
```

If no history remains, explain the prior controlled exercise:

- Deploy a temporary release.
- Upgrade to a nonexistent image tag.
- Observe Helm rollback.
- Confirm the active `phase2` release remains `1/1 Running`.
- Remove the temporary release.

### Explain

Application recovery is demonstrated by Helm history and rollback. The rollback
does not claim database or persistent-data recovery because the sample app is
stateless.

## Demo 14: Show infrastructure cleanup capability

### Demonstrate

Explain and show, but do not execute destroy, the Phase 8 inventory and
teardown procedure:

```powershell
aws eks list-nodegroups --cluster-name eks-platform-lab --region eu-north-1
aws elbv2 describe-load-balancers --region eu-north-1
aws ec2 describe-volumes --region eu-north-1
aws ec2 describe-addresses --region eu-north-1
aws ecr describe-repositories --region eu-north-1
aws s3api list-object-versions `
  --bucket eks-platform-state-237468938923 `
  --prefix aws-kubernetes-platform/lab/terraform.tfstate
```

The actual Terraform destroy command should be run only in an approved
teardown window:

```powershell
terraform -chdir=infra/envs/lab destroy
```

### Explain

The lab is designed to be disposable. Teardown must account for:

- EKS and node groups.
- NAT Gateway.
- Public IPv4 addresses.
- EC2/EBS volumes.
- Load balancers.
- ECR images.
- CloudWatch log groups.
- S3 state versions.
- Snapshots or backups.
- Ongoing billing after state/config cleanup.

The S3 state bucket may be retained intentionally until the project is ended.

## 15. Suggested presentation sequence

For a 20-minute demonstration:

1. GitHub repository and protected `main`.
2. Terraform foundation and plan/identity model.
3. Live EKS cluster and node.
4. Helm release and sample `/healthz` `/readyz`.
5. Security and NetworkPolicies.
6. Encrypted node and ECR image.
7. CI/CD and OIDC roles.
8. Rollback.
9. Temporary observability and alert delivery.
10. Cleanup and billable-resource awareness.

For a 45-minute technical demonstration, add:

- Rendered Helm templates.
- Terraform plan output.
- Kubernetes SecurityContext and NetworkPolicy YAML.
- AWS IAM trust policies.
- OIDC job logs.
- Helm history.
- Prometheus query examples.
- Grafana dashboard.
- Alertmanager webhook payload.
- Post-cleanup AWS inventory.

## 16. What the project does not demonstrate yet

Be explicit:

- It is not a production-ready SLO or HA design.
- There is no internet-facing ingress.
- There is no app-level authentication.
- There is no database or persistent data.
- There is no production multi-AZ node design.
- There is no backup/restore exercise.
- It is not a tested disaster-recovery region design.
- It does not leave a permanent observability stack running.
- Teardown has not yet been executed in the Phase 8 acceptance exercise.

## 17. Final explanation

The project demonstrates a repeatable path from source code to a live EKS
service using Terraform, GitHub Actions, Helm, IAM/OIDC, ECR, private workers,
network isolation, encrypted node storage, resource controls, health checks,
observability, and rollback.

Its strongest lesson is separation of responsibilities:

- Terraform provisions infrastructure.
- GitHub validates changes.
- OIDC supplies short-lived AWS credentials.
- Helm deploys the application.
- Kubernetes manages pod health and scaling.
- NetworkPolicy limits pod traffic.
- Metrics and alerts provide operational evidence.
- Cleanup prevents idle resources from continuing to accrue cost.


# Phase 8 – Upgrade the disposable lab means practising an EKS version upgrade on your temporary learning environment.

Your project runbook records a rebuild on EKS 1.36, intended for a later 1.37 upgrade.
What will happen?
1. Check the current environment — confirm cluster health, node versions, application health and resource costs.
2. Check compatibility — confirm the next Kubernetes version supports your nodes, application and EKS add-ons.
3. Upgrade the control plane — update the EKS managed Kubernetes version.
4. Upgrade worker nodes — replace or update workers to a compatible version. Your single-node lab may experience downtime.
5. Update add-ons — align VPC CNI, CoreDNS and kube-proxy versions with the upgraded cluster.
6. Verify the application — check node readiness, pods, Helm release and application health.
7. Record the results — document versions, issues, downtime and costs in eval.md.