output "account_id" {
  value = data.aws_caller_identity.current.account_id
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnet_ids" {
  value = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.vpc.private_subnet_ids
}

output "cluster_name" {
  value = module.eks.cluster_name
}

output "cluster_endpoint" {
  value = module.eks.cluster_endpoint
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "infrastructure_role_arn" {
  value = module.iam.infrastructure_role_arn
}

output "image_publish_role_arn" {
  value = module.iam.image_publish_role_arn
}

output "cluster_deploy_role_arn" {
  value = module.iam.cluster_deploy_role_arn
}

output "github_connection_arn" {
  value = aws_codestarconnections_connection.github.arn
}

output "github_connection_status" {
  value = aws_codestarconnections_connection.github.connection_status
}

output "deploy_runner_connection_arn" {
  value = local.deploy_runner_connection_arn
}
