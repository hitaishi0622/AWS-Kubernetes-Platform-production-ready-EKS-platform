# Phase 3 plan review

The exact plan, resource exposure, and charge estimate must be reviewed before
any `terraform apply`.

At minimum, record:

- AWS account ID and profile
- Workload region
- Terraform plan timestamp and commit
- VPC and subnet CIDRs
- Operator public CIDR allow-list
- EKS and add-on versions
- Node instance type and min/desired/max bounds
- ECR lifecycle and mutability settings
- OIDC subject conditions
- Human, infrastructure, image-publishing, and deployment role ARNs
- Estimated control-plane, EC2, EBS, NAT, public IPv4, ECR, and state charges

Do not commit the plan, `terraform.tfstate`, credentials, kubeconfig, or
unredacted sensitive values.
