$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$kubeconfig = Join-Path $repoRoot "eks-platform-lab.kubeconfig"
$namespace = "phase7-observability"
$env:KUBECONFIG = $kubeconfig

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts 2>$null
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/ 2>$null
helm repo update

kubectl --kubeconfig $kubeconfig create namespace $namespace --dry-run=client -o yaml |
  kubectl --kubeconfig $kubeconfig apply -f -

$rng = [Security.Cryptography.RandomNumberGenerator]::Create()
$bytes = New-Object byte[] 24
$rng.GetBytes($bytes)
$rng.Dispose()
$password = -join ($bytes | ForEach-Object { $_.ToString("x2") })
kubectl --kubeconfig $kubeconfig -n $namespace create secret generic phase7-grafana-admin `
  --from-literal=admin-user=admin `
  --from-literal=admin-password=$password `
  --dry-run=client -o yaml |
  kubectl --kubeconfig $kubeconfig apply -f -

helm upgrade --install metrics-server metrics-server/metrics-server `
  --namespace kube-system `
  --wait `
  --timeout 10m

helm upgrade --install phase7 prometheus-community/kube-prometheus-stack `
  --namespace $namespace `
  --version 96.5.0 `
  --wait `
  --timeout 15m `
  --values (Join-Path $repoRoot "observability\values-phase7.yaml")

kubectl --kubeconfig $kubeconfig apply -f (Join-Path $repoRoot "observability\phase7-resources.yaml")
kubectl --kubeconfig $kubeconfig apply -f (Join-Path $repoRoot "observability\phase7-dashboard.yaml")

kubectl --kubeconfig $kubeconfig -n $namespace wait pod `
  --for=condition=Ready --all --timeout=10m

Write-Output "Phase 7 stack is ready."
Write-Output "Grafana: kubectl --kubeconfig `"$kubeconfig`" -n $namespace port-forward svc/phase7-grafana 3000:80"
Write-Output "Prometheus: kubectl --kubeconfig `"$kubeconfig`" -n $namespace port-forward svc/phase7-kube-prometheus-prometheus 9090:9090"
Write-Output "Grafana user: admin"
Write-Output "Grafana password: $password"
