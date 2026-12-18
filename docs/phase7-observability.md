# Phase 7 observability exercise

Phase 7 uses an ephemeral, in-cluster Prometheus/Grafana stack for the EKS
learning lab. It does not create AWS CloudWatch dashboards, alarms, load
balancers, or managed metrics resources.

## Boundaries

- Metrics retention: 6 hours.
- Prometheus storage: in-memory/emptyDir; no persistent volume.
- Grafana storage: no persistence.
- Alertmanager storage: no persistence.
- Dashboard access: local `kubectl port-forward` only.
- Scope: the sample deployment in `eks-platform-demo` plus Kubernetes/node
  metrics from the temporary stack.
- Cleanup: uninstall Helm releases and delete `phase7-observability`.

## Start the exercise

Run from the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File ".\scripts\phase7-observe.ps1"
```

The script installs Metrics Server, Prometheus, Alertmanager, kube-state-metrics,
Grafana, and a temporary webhook
receiver. The script outputs Grafana's local port-forward command and a
randomly generated Grafana password.

Open Grafana locally:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig -n phase7-observability port-forward svc/phase7-grafana 3000:80
```

Open `http://localhost:3000`, sign in as `admin`, and open the
`Phase 7 - EKS Sample` dashboard.

Open Prometheus locally:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig -n phase7-observability port-forward svc/phase7-prometheus-server 9090:80
```

Open `http://127.0.0.1:9090`.

Useful Prometheus operations:

- **Status > Targets**: verify all Kubernetes/API/node/cAdvisor and
  kube-state-metrics targets.
- **Alerts**: inspect `Phase7SampleUnavailable`.
- **Graph/Table**: switch the result view.
- Run `up` to verify that scraped targets are reachable.
- Run sample ready-pod, CPU, memory, and restart queries.

Open Alertmanager locally:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig -n phase7-observability port-forward svc/phase7-alertmanager 9093:9093
```

Open `http://127.0.0.1:9093`.

Use **Alerts** to view active alert groups, **Silences** for temporary
suppression, and **Status** for the route and cluster configuration.

## Controlled alert test

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File ".\scripts\phase7-test-alert.ps1"
```

The script sends a unique `Phase7SampleUnavailable` test alert directly to
Alertmanager. This deterministically verifies Alertmanager routing to the
temporary webhook independently of Prometheus evaluation timing.

Verify delivery:

```powershell
kubectl --kubeconfig .\eks-platform-lab.kubeconfig -n phase7-observability exec deployment/phase7-alert-webhook -- cat /tmp/alerts.log
```

The webhook record demonstrates that the alert reached an explicit temporary
notification destination.

## Dashboard panels

- Ready sample pods.
- Sample container CPU cores.
- Sample container working-set memory.
- Sample container restart count.
- Node and cluster metrics provided by the temporary stack.

The sample app currently exposes health JSON but no Prometheus metrics endpoint.
Dashboard availability is based on Kubernetes pod readiness and kube-state
metrics, not application-request counters.

## Cleanup

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass `
  -File ".\scripts\phase7-cleanup.ps1"
```

The cleanup removes Metrics Server, the observability Helm release, and the
`phase7-observability` namespace. It does not destroy the EKS cluster or sample
workload.
