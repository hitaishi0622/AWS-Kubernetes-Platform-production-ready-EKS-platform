variable "project_name" {
  type    = string
  default = "eks-platform-lab-deploy-runner"
}

variable "region" {
  type = string
}

variable "github_repository_url" {
  type = string
}

variable "github_connection_arn" {
  type = string
}

variable "enable_webhook" {
  type    = bool
  default = false
}

variable "vpc_id" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "private_subnet_arns" {
  type = list(string)
}

variable "security_group_id" {
  type = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
