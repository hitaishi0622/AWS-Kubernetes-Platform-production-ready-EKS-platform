output "vpc_id" {
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "availability_zones" {
  value = local.azs
}

output "deploy_runner_security_group_id" {
  value = aws_security_group.deploy_runner.id
}

output "private_subnet_arns" {
  value = aws_subnet.private[*].arn
}
