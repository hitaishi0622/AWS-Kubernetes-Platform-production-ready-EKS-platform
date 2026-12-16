output "github_oidc_provider_arn" {
  value = aws_iam_openid_connect_provider.github.arn
}

output "infrastructure_role_arn" {
  value = aws_iam_role.infrastructure.arn
}

output "image_publish_role_arn" {
  value = aws_iam_role.image_publish.arn
}

output "cluster_deploy_role_arn" {
  value = aws_iam_role.cluster_deploy.arn
}
