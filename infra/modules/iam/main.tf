data "aws_partition" "current" {}

data "tls_certificate" "github" {
  url = "https://token.actions.githubusercontent.com"
}

locals {
  github_oidc_issuer         = "https://token.actions.githubusercontent.com"
  github_repository_parts    = split("/", var.github_repository)
  github_oidc_subject_prefix = "repo:${local.github_repository_parts[0]}@${var.github_owner_id}/${local.github_repository_parts[1]}@${var.github_repository_id}"
  common_tags = merge(var.tags, {
    Module = "iam"
  })
}

resource "aws_iam_openid_connect_provider" "github" {
  url = local.github_oidc_issuer

  client_id_list = ["sts.amazonaws.com"]
  thumbprint_list = [
    data.tls_certificate.github.certificates[0].sha1_fingerprint
  ]

  tags = local.common_tags
}

data "aws_iam_policy_document" "github_assume" {
  for_each = toset(["infra", "image", "deploy"])

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = each.key == "infra" ? [
        "${local.github_oidc_subject_prefix}:environment:eks-infra"
        ] : each.key == "deploy" ? [
        "${local.github_oidc_subject_prefix}:environment:eks-lab"
        ] : [
        "${local.github_oidc_subject_prefix}:environment:eks-publish"
      ]
    }
  }
}

resource "aws_iam_role" "infrastructure" {
  name                 = "${var.name}-infrastructure"
  assume_role_policy   = data.aws_iam_policy_document.github_assume["infra"].json
  max_session_duration = 3600
  tags                 = local.common_tags
}

resource "aws_iam_role_policy_attachment" "infrastructure" {
  for_each = toset(var.infrastructure_managed_policy_arns)

  role       = aws_iam_role.infrastructure.name
  policy_arn = each.value
}

resource "aws_iam_role" "image_publish" {
  name                 = "${var.name}-image-publish"
  assume_role_policy   = data.aws_iam_policy_document.github_assume["image"].json
  max_session_duration = 3600
  tags                 = local.common_tags
}

data "aws_iam_policy_document" "image_publish" {
  statement {
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    effect = "Allow"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:CompleteLayerUpload",
      "ecr:GetDownloadUrlForLayer",
      "ecr:InitiateLayerUpload",
      "ecr:PutImage",
      "ecr:UploadLayerPart",
      "ecr:BatchGetImage",
      "ecr:DescribeImages"
    ]
    resources = [var.ecr_repository_arn]
  }
}

resource "aws_iam_role_policy" "image_publish" {
  name   = "ecr-publish"
  role   = aws_iam_role.image_publish.id
  policy = data.aws_iam_policy_document.image_publish.json
}

resource "aws_iam_role" "cluster_deploy" {
  name                 = "${var.name}-cluster-deploy"
  assume_role_policy   = data.aws_iam_policy_document.github_assume["deploy"].json
  max_session_duration = 3600
  tags                 = local.common_tags
}

data "aws_iam_policy_document" "cluster_deploy" {
  statement {
    effect = "Allow"
    actions = [
      "eks:DescribeCluster"
    ]
    resources = [var.eks_cluster_arn]
  }

  statement {
    effect    = "Allow"
    actions   = ["ecr:DescribeImages"]
    resources = [var.ecr_repository_arn]
  }
}

resource "aws_iam_role_policy" "cluster_deploy" {
  name   = "eks-describe"
  role   = aws_iam_role.cluster_deploy.id
  policy = data.aws_iam_policy_document.cluster_deploy.json
}

resource "aws_eks_access_entry" "deploy" {
  cluster_name  = var.eks_cluster_name
  principal_arn = aws_iam_role.cluster_deploy.arn
  type          = "STANDARD"
  tags          = local.common_tags
}

resource "aws_eks_access_policy_association" "deploy" {
  cluster_name  = var.eks_cluster_name
  principal_arn = aws_eks_access_entry.deploy.principal_arn
  policy_arn    = "arn:${data.aws_partition.current.partition}:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"

  access_scope {
    type       = "namespace"
    namespaces = ["eks-platform-demo"]
  }

  depends_on = [aws_eks_access_entry.deploy]
}

resource "aws_eks_access_entry" "human" {
  for_each = toset(var.human_role_arns)

  cluster_name  = var.eks_cluster_name
  principal_arn = each.value
  type          = "STANDARD"
  tags          = local.common_tags
}

resource "aws_eks_access_policy_association" "human" {
  for_each = aws_eks_access_entry.human

  cluster_name  = var.eks_cluster_name
  principal_arn = each.value.principal_arn
  policy_arn    = "arn:${data.aws_partition.current.partition}:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

  access_scope {
    type = "cluster"
  }

  depends_on = [aws_eks_access_entry.human]
}
