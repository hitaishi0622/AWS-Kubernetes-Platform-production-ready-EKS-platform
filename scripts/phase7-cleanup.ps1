$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$kubeconfig = Join-Path $repoRoot "eks-platform-lab.kubeconfig"
$env:KUBECONFIG = $kubeconfig

helm uninstall phase7 --namespace phase7-observability --wait
helm uninstall phase7-grafana --namespace phase7-observability --wait
helm uninstall metrics-server --namespace kube-system --wait
kubectl --kubeconfig $kubeconfig delete namespace phase7-observability --wait=true --timeout=5m

Write-Output "Phase 7 observability resources removed."
