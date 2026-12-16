variable "region" {
  type    = string
  default = "eu-north-1"
}

variable "owner" {
  type    = string
  default = "hitaishi"
}

variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.20.0.0/20", "10.20.16.0/20"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.20.128.0/20", "10.20.144.0/20"]
}

variable "endpoint_public_access_cidrs" {
  type = list(string)

  validation {
    condition     = length(var.endpoint_public_access_cidrs) > 0
    error_message = "Set the approved operator public IPv4 CIDR(s); 0.0.0.0/0 is never accepted."
  }

  validation {
    condition     = !contains(var.endpoint_public_access_cidrs, "0.0.0.0/0")
    error_message = "0.0.0.0/0 is not allowed for the EKS public API endpoint."
  }
}

variable "kubernetes_version" {
  type    = string
  default = "1.37"
}

variable "vpc_cni_addon_version" {
  type    = string
  default = "v1.23.4-eksbuild.1"
}

variable "coredns_addon_version" {
  type    = string
  default = "v1.14.7-eksbuild.44"
}

variable "kube_proxy_addon_version" {
  type    = string
  default = "v1.37.0-eksbuild.48"
}

variable "node_instance_type" {
  type    = string
  default = "t3.small"
}

variable "node_min_size" {
  type    = number
  default = 1
}

variable "node_desired_size" {
  type    = number
  default = 1
}

variable "node_max_size" {
  type    = number
  default = 2
}

variable "ecr_repository_name" {
  type    = string
  default = "eks-platform-sample"
}

variable "github_repository" {
  type    = string
  default = "hitaishi0622/AWS-Kubernetes-Platform-production-ready-EKS-platform"
}

variable "github_owner_id" {
  type        = string
  description = "Immutable GitHub owner ID included in GitHub OIDC subject claims."
  default     = "108267300"
}

variable "github_repository_id" {
  type        = string
  description = "Immutable GitHub repository ID included in GitHub OIDC subject claims."
  default     = "1496613920"
}

variable "enable_deploy_runner" {
  type        = bool
  description = "Create the VPC-connected ephemeral AWS CodeBuild runner after authorizing the GitHub CodeConnections app."
  default     = false
}

variable "enable_deploy_runner_webhook" {
  type        = bool
  description = "Create the GitHub workflow-job webhook after its app installation permissions are confirmed."
  default     = false
}

variable "deploy_runner_connection_arn" {
  type        = string
  description = "Optional authorized GitHub connection ARN for the deploy runner; defaults to the Terraform-created connection."
  default     = ""
}

variable "human_role_arns" {
  type    = list(string)
  default = []
}

variable "infrastructure_managed_policy_arns" {
  type    = list(string)
  default = []
}
