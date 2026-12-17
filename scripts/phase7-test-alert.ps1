$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$kubeconfig = Join-Path $repoRoot "eks-platform-lab.kubeconfig"
$env:KUBECONFIG = $kubeconfig
$namespace = "eks-platform-demo"

Write-Output "Scaling the sample to zero for the availability alert test..."
kubectl --kubeconfig $kubeconfig -n $namespace scale deployment/phase2-eks-platform-sample --replicas=0

Write-Output "Waiting 75 seconds for the alert to fire..."
Start-Sleep -Seconds 75

kubectl --kubeconfig $kubeconfig -n phase7-observability exec deployment/phase7-alert-webhook -- cat /tmp/alerts.log

Write-Output "Restoring the sample..."
kubectl --kubeconfig $kubeconfig -n $namespace scale deployment/phase2-eks-platform-sample --replicas=1
kubectl --kubeconfig $kubeconfig -n $namespace rollout status deployment/phase2-eks-platform-sample --timeout=10m
