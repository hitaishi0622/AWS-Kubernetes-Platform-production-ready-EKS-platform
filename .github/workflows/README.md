# GitHub Actions workflows

Workflow files will be added in later phases. Pull-request checks must not
receive AWS credentials. Use GitHub OIDC with narrowly scoped roles from
approved refs; Terraform apply and destroy must be manually triggered and
approval-gated.
