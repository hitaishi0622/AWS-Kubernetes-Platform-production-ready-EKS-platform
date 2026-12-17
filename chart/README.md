# Helm chart

The chart packages the stateless sample service for the EKS learning lab.

## Lab contract

- Namespace: `eks-platform-demo`
- Service account: `sample-service`
- Service: internal `ClusterIP` on port `8080`
- Image: configured through `image.repository` and `image.tag`
- Health: `/healthz` liveness/readiness startup probes
- Readiness endpoint: `/readyz`
- Resource requests: `50m` CPU and `64Mi` memory
- Resource limits: `250m` CPU and `128Mi` memory
- Service-account token mounting: disabled by default
- Namespace creation: available for local/admin installs; CI deployment uses
  the pre-created namespace and disables the namespace manifest

The pod runs as UID/GID `10001`, drops all Linux capabilities, uses
`RuntimeDefault` seccomp, allows no privilege escalation, and uses a read-only
root filesystem.

The chart enables default-deny ingress and egress network policies. The sample
service permits ingress from pods in the same namespace on TCP port `8080` and
allows DNS traffic to `kube-system`. No outbound AWS or internet access is
required by the stateless application.

## Validate locally

Requires Helm.

```powershell
helm lint chart --values chart/values.yaml
helm template phase2 chart --namespace eks-platform-demo --values chart/values.yaml
```

Set the image explicitly for a real deployment:

```powershell
helm upgrade --install phase2 chart `
  --namespace eks-platform-demo `
  --create-namespace `
  --set image.repository=<registry-and-repository> `
  --set image.tag=<immutable-tag>
```
