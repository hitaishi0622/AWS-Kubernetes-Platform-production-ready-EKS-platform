variable "name" {
  type = string
}

variable "github_repository" {
  type = string
}

variable "ecr_repository_arn" {
  type = string
}

variable "eks_cluster_name" {
  type = string
}

variable "eks_cluster_arn" {
  type = string
}

variable "human_role_arns" {
  type    = list(string)
  default = []
}

variable "infrastructure_managed_policy_arns" {
  type    = list(string)
  default = []
}

variable "tags" {
  type    = map(string)
  default = {}
}
