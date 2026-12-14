# Terraform infrastructure

Terraform will be added after the account, region, budget, identity, and
provisioning gates are reviewed. The approved workload region is `eu-north-1`.
Use an explicit manual plan/apply/destroy flow from protected `main`; never
apply an unreviewed plan or commit state and credentials.
