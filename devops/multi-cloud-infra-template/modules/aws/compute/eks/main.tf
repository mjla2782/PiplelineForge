terraform {
  required_version = ">= 1.8"
}

# ──────────────────────────────────────────────
# AWS EKS Module
# EKS Cluster, Managed Node Groups, IRSA, VPC CNI
# ──────────────────────────────────────────────

locals {
  cluster_name = "${var.environment}-eks"
  common_tags = merge(var.tags, {
    Environment = var.environment
    ManagedBy   = "terraform"
    Module      = "aws/compute/eks"
  })
}

data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

# ─── EKS Cluster Role ─────────────────────────
resource "aws_iam_role" "cluster" {
  name = "${var.environment}-eks-cluster-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "eks.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "cluster_policy" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEKSClusterPolicy"
}

resource "aws_iam_role_policy_attachment" "service_policy" {
  role       = aws_iam_role.cluster.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEKSServicePolicy"
}

# ─── EKS Cluster ──────────────────────────────
resource "aws_eks_cluster" "this" {
  name     = local.cluster_name
  role_arn = aws_iam_role.cluster.arn
  version  = var.cluster_version

  vpc_config {
    subnet_ids              = var.subnet_ids
    endpoint_private_access = var.endpoint_private_access
    endpoint_public_access  = var.endpoint_public_access
    public_access_cidrs     = var.public_access_cidrs
    security_group_ids      = var.security_group_ids
  }

  enabled_cluster_log_types = var.cluster_log_types

  tags = local.common_tags

  depends_on = [
    aws_iam_role_policy_attachment.cluster_policy,
    aws_iam_role_policy_attachment.service_policy
  ]
}

# ─── OIDC Provider (for IRSA) ─────────────────
data "tls_certificate" "cluster" {
  url = aws_eks_cluster.this.identity[0].oidc[0].issuer
}

resource "aws_iam_openid_connect_provider" "this" {
  count = var.enable_irsa ? 1 : 0

  client_id_list  = ["sts.amazonaws.com"]
  thumbprint_list = [data.tls_certificate.cluster.certificates[0].sha1_fingerprint]
  url             = aws_eks_cluster.this.identity[0].oidc[0].issuer

  tags = local.common_tags
}

# ─── Cluster Security Group ───────────────────
resource "aws_security_group" "cluster" {
  count = var.create_cluster_security_group ? 1 : 0

  name        = "${var.environment}-eks-cluster-sg"
  description = "Security group for EKS cluster ${local.cluster_name}"
  vpc_id      = var.vpc_id

  ingress {
    description = "Cluster API access from VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = var.cluster_api_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${var.environment}-eks-cluster-sg"
    "kubernetes.io/cluster/${local.cluster_name}" = "owned"
  })
}

# ─── Node IAM Role ────────────────────────────
resource "aws_iam_role" "node" {
  name = "${var.environment}-eks-node-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy_attachment" "node_worker" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEKSWorkerNodePolicy"
}

resource "aws_iam_role_policy_attachment" "node_cni" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEKS_CNI_Policy"
}

resource "aws_iam_role_policy_attachment" "node_ecr" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_role_policy_attachment" "node_ssm" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# ─── Managed Node Groups ──────────────────────
resource "aws_eks_node_group" "managed" {
  for_each = var.managed_node_groups

  cluster_name    = aws_eks_cluster.this.name
  node_group_name = each.key
  node_role_arn   = aws_iam_role.node.arn
  subnet_ids      = var.node_subnet_ids
  version         = var.cluster_version
  instance_types  = each.value.instance_types
  disk_size       = lookup(each.value, "disk_size", 50)
  capacity_type   = lookup(each.value, "capacity_type", "ON_DEMAND")
  release_version = lookup(each.value, "release_version", null)

  scaling_config {
    desired_size = lookup(each.value, "desired_size", 2)
    max_size     = lookup(each.value, "max_size", 6)
    min_size     = lookup(each.value, "min_size", 1)
  }

  dynamic "update_config" {
    for_each = lookup(each.value, "max_unavailable", null) != null ? [1] : []
    content {
      max_unavailable = each.value.max_unavailable
    }
  }

  labels = merge(
    { "nodegroup" = each.key },
    lookup(each.value, "labels", {})
  )

  tags = merge(local.common_tags, {
    Name = "${var.environment}-eks-${each.key}"
  })

  depends_on = [
    aws_iam_role_policy_attachment.node_worker,
    aws_iam_role_policy_attachment.node_cni,
    aws_eks_cluster.this
  ]
}

# ─── VPC CNI Add-on ──────────────────────────
resource "aws_eks_addon" "vpc_cni" {
  count = var.enable_vpc_cni ? 1 : 0

  cluster_name = aws_eks_cluster.this.name
  addon_name   = "vpc-cni"
  addon_version = var.vpc_cni_version

  resolve_conflicts = "OVERWRITE"

  tags = local.common_tags
}

# ─── CoreDNS Add-on ──────────────────────────
resource "aws_eks_addon" "coredns" {
  count = var.enable_coredns ? 1 : 0

  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "coredns"
  addon_version = var.coredns_version

  resolve_conflicts = "OVERWRITE"

  tags = local.common_tags
}

# ─── kube-proxy Add-on ───────────────────────
resource "aws_eks_addon" "kube_proxy" {
  count = var.enable_kube_proxy ? 1 : 0

  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "kube-proxy"
  addon_version = var.kube_proxy_version

  resolve_conflicts = "OVERWRITE"

  tags = local.common_tags
}

# ─── IRSA — Example IAM Role for Service Account ──
resource "aws_iam_role" "irsa" {
  for_each = var.irsa_roles

  name = "${var.environment}-${each.key}-irsa"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.this[0].arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          StringEquals = {
            "${replace(aws_eks_cluster.this.identity[0].oidc[0].issuer, "https://", "")}:sub" = "system:serviceaccount:${each.value.namespace}:${each.value.service_account}"
          }
        }
      }
    ]
  })

  managed_policy_arns = each.value.policy_arns

  tags = local.common_tags

  depends_on = [aws_iam_openid_connect_provider.this]
}