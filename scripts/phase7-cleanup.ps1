param(
    [string]$AwsProfile = "eks-project"
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$kubeconfig = Join-Path $repoRoot "eks-platform-lab.kubeconfig"
$env:KUBECONFIG = $kubeconfig

helm uninstall phase7 --namespace phase7-observability --wait
helm uninstall phase7-grafana --namespace phase7-observability --wait
helm uninstall metrics-server --namespace kube-system --wait
kubectl --kubeconfig $kubeconfig delete namespace phase7-observability --wait=true --timeout=5m

aws eks update-nodegroup-config `
  --profile $AwsProfile `
  --region eu-north-1 `
  --cluster-name eks-platform-lab `
  --nodegroup-name eks-platform-lab-nodes-encrypted `
  --scaling-config minSize=1,maxSize=2,desiredSize=1
aws eks wait nodegroup-active `
  --profile $AwsProfile `
  --region eu-north-1 `
  --cluster-name eks-platform-lab `
  --nodegroup-name eks-platform-lab-nodes-encrypted

Write-Output "Phase 7 observability resources removed."
