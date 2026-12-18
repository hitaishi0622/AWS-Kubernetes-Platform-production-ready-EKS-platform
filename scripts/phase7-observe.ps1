param(
    [string]$AwsProfile = "eks-project"
)

$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$kubeconfig = Join-Path $repoRoot "eks-platform-lab.kubeconfig"
$namespace = "phase7-observability"
$env:KUBECONFIG = $kubeconfig

helm repo add prometheus-community https://prometheus-community.github.io/helm-charts 2>$null
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/ 2>$null
helm repo add grafana https://grafana.github.io/helm-charts 2>$null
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

kubectl --kubeconfig $kubeconfig apply -f (Join-Path $repoRoot "observability\phase7-resources.yaml")
kubectl --kubeconfig $kubeconfig apply -f (Join-Path $repoRoot "observability\phase7-dashboard.yaml")

aws eks update-nodegroup-config `
  --profile $AwsProfile `
  --region eu-north-1 `
  --cluster-name eks-platform-lab `
  --nodegroup-name eks-platform-lab-nodes-encrypted `
  --scaling-config minSize=1,maxSize=2,desiredSize=2
aws eks wait nodegroup-active `
  --profile $AwsProfile `
  --region eu-north-1 `
  --cluster-name eks-platform-lab `
  --nodegroup-name eks-platform-lab-nodes-encrypted
kubectl --kubeconfig $kubeconfig wait nodes --for=condition=Ready --all --timeout=10m

helm upgrade --install metrics-server metrics-server/metrics-server `
  --namespace kube-system `
  --version 3.14.0 `
  --wait `
  --timeout 10m

helm upgrade --install phase7 prometheus-community/prometheus `
  --namespace $namespace `
  --version 31.3.1 `
  --wait `
  --timeout 15m `
  --values (Join-Path $repoRoot "observability\values-phase7.yaml")

kubectl --kubeconfig $kubeconfig -n $namespace get configmap phase7-prometheus-server -o json |
  python -c "import sys,json; d=json.load(sys.stdin); s=d['data']['prometheus.yml']; s=s.replace('rule_files:\\n- /etc/prometheus/rules/phase7/*.yaml\\n',''); needle='- /etc/config/alerts\\n'; extra='- /etc/prometheus/rules/phase7/*.yaml\\n'; s=s.replace(needle, needle+extra) if extra not in s else s; d['data']['prometheus.yml']=s; print(json.dumps(d))" |
  kubectl --kubeconfig $kubeconfig apply -f -

kubectl --kubeconfig $kubeconfig -n $namespace rollout restart deployment/phase7-prometheus-server
kubectl --kubeconfig $kubeconfig -n $namespace rollout status deployment/phase7-prometheus-server --timeout=5m

helm upgrade --install phase7-grafana grafana/grafana `
  --namespace $namespace `
  --version 10.5.15 `
  --wait `
  --timeout 10m `
  --values (Join-Path $repoRoot "observability\grafana-values-phase7.yaml")

kubectl --kubeconfig $kubeconfig -n $namespace wait pod `
  --for=condition=Ready --all --timeout=10m

Write-Output "Phase 7 stack is ready."
Write-Output "Grafana: kubectl --kubeconfig `"$kubeconfig`" -n $namespace port-forward svc/phase7-grafana 3000:80"
Write-Output "Prometheus: kubectl --kubeconfig `"$kubeconfig`" -n $namespace port-forward svc/phase7-prometheus-server 9090:80"
Write-Output "Alertmanager: kubectl --kubeconfig `"$kubeconfig`" -n $namespace port-forward svc/phase7-alertmanager 9093:9093"
Write-Output "Grafana URL: http://127.0.0.1:3000"
Write-Output "Prometheus URL: http://127.0.0.1:9090"
Write-Output "Alertmanager URL: http://127.0.0.1:9093"
Write-Output "Grafana user: admin"
Write-Output "Grafana password: $password"
