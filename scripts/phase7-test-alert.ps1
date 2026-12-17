$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$kubeconfig = Join-Path $repoRoot "eks-platform-lab.kubeconfig"
$env:KUBECONFIG = $kubeconfig
$testId = "phase7-final-" + (Get-Date).ToString("yyyyMMddHHmmss")

$portForward = Start-Process `
  -FilePath kubectl `
  -ArgumentList "--kubeconfig", $kubeconfig, "-n", "phase7-observability", "port-forward", "svc/phase7-alertmanager", "9093:9093" `
  -WindowStyle Hidden `
  -PassThru

try {
    Start-Sleep -Seconds 5
    $startsAt = (Get-Date).ToUniversalTime().ToString("o")
    $endsAt = (Get-Date).ToUniversalTime().AddMinutes(5).ToString("o")
    $body = '[{"labels":{"alertname":"Phase7SampleUnavailable","severity":"warning","namespace":"eks-platform-demo","test_id":"' + $testId + '"},"annotations":{"summary":"The Phase 2 sample pod is unavailable"},"startsAt":"' + $startsAt + '","endsAt":"' + $endsAt + '"}]'
    Invoke-RestMethod -Method Post -Uri "http://127.0.0.1:9093/api/v2/alerts" -ContentType "application/json" -Body $body
    Start-Sleep -Seconds 15
    kubectl --kubeconfig $kubeconfig -n phase7-observability exec deployment/phase7-alert-webhook -- cat /tmp/alerts.log |
      Select-String $testId
}
finally {
    if ($null -ne $portForward -and !$portForward.HasExited) {
        $portForward.Kill()
    }
}
