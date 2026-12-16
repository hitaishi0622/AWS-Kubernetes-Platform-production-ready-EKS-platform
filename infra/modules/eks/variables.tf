variable "name" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "deploy_runner_security_group_id" {
  type = string
}

variable "endpoint_public_access_cidrs" {
  type = list(string)

  validation {
    condition     = length(var.endpoint_public_access_cidrs) > 0
    error_message = "At least one restricted operator CIDR is required."
  }

  validation {
    condition     = !contains(var.endpoint_public_access_cidrs, "0.0.0.0/0")
    error_message = "0.0.0.0/0 is not allowed for the EKS public API endpoint."
  }
}

variable "kubernetes_version" {
  type = string
}

variable "vpc_cni_addon_version" {
  type = string
}

variable "coredns_addon_version" {
  type = string
}

variable "kube_proxy_addon_version" {
  type = string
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

variable "tags" {
  type    = map(string)
  default = {}
}
