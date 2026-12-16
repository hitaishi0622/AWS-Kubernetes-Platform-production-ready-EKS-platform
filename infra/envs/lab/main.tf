terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }

  backend "s3" {}
}

provider "aws" {
  region = var.region
}

data "aws_caller_identity" "current" {}

locals {
  name                         = "eks-platform-lab"
  deploy_runner_connection_arn = var.deploy_runner_connection_arn != "" ? var.deploy_runner_connection_arn : aws_codestarconnections_connection.github.arn
  tags = {
    Project     = "aws-kubernetes-platform"
    Environment = "lab"
    Owner       = var.owner
    ManagedBy   = "terraform"
  }
}

module "vpc" {
  source = "../../modules/vpc"

  name                 = local.name
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  tags                 = local.tags
}

module "eks" {
  source = "../../modules/eks"

  name                            = local.name
  private_subnet_ids              = module.vpc.private_subnet_ids
  endpoint_public_access_cidrs    = var.endpoint_public_access_cidrs
  kubernetes_version              = var.kubernetes_version
  vpc_cni_addon_version           = var.vpc_cni_addon_version
  coredns_addon_version           = var.coredns_addon_version
  kube_proxy_addon_version        = var.kube_proxy_addon_version
  node_instance_type              = var.node_instance_type
  node_min_size                   = var.node_min_size
  node_desired_size               = var.node_desired_size
  node_max_size                   = var.node_max_size
  deploy_runner_security_group_id = module.vpc.deploy_runner_security_group_id
  tags                            = local.tags
}

module "ecr" {
  source = "../../modules/ecr"

  repository_name = var.ecr_repository_name
  tags            = local.tags
}

module "iam" {
  source = "../../modules/iam"

  name                               = local.name
  github_repository                  = var.github_repository
  github_owner_id                    = var.github_owner_id
  github_repository_id               = var.github_repository_id
  ecr_repository_arn                 = module.ecr.repository_arn
  eks_cluster_name                   = module.eks.cluster_name
  eks_cluster_arn                    = module.eks.cluster_arn
  human_role_arns                    = var.human_role_arns
  infrastructure_managed_policy_arns = var.infrastructure_managed_policy_arns
  tags                               = local.tags
}

module "deploy_runner" {
  count  = var.enable_deploy_runner ? 1 : 0
  source = "../../modules/deploy_runner"

  project_name          = "eks-platform-lab-deploy-runner"
  region                = var.region
  github_repository_url = "https://github.com/${var.github_repository}.git"
  github_connection_arn = local.deploy_runner_connection_arn
  enable_webhook        = var.enable_deploy_runner_webhook
  vpc_id                = module.vpc.vpc_id
  private_subnet_ids    = module.vpc.private_subnet_ids
  private_subnet_arns   = module.vpc.private_subnet_arns
  security_group_id     = module.vpc.deploy_runner_security_group_id
  tags                  = local.tags
}

resource "aws_codestarconnections_connection" "github" {
  name          = "eks-platform-lab-github"
  provider_type = "GitHub"
  tags          = local.tags
}
