output "cluster_id" {
  description = "The ID of the EKS cluster"
  value       = aws_eks_cluster.this.id
}

output "cluster_name" {
  description = "The name of the EKS cluster"
  value       = aws_eks_cluster.this.name
}

output "cluster_arn" {
  description = "The ARN of the EKS cluster"
  value       = aws_eks_cluster.this.arn
}

output "cluster_endpoint" {
  description = "The API server endpoint URL"
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_version" {
  description = "The Kubernetes version of the cluster"
  value       = aws_eks_cluster.this.version
}

output "cluster_security_group_id" {
  description = "The security group ID for the cluster"
  value = var.create_cluster_security_group
    ? aws_security_group.cluster[0].id
    : null
}

output "cluster_oidc_issuer_url" {
  description = "The OIDC issuer URL for the cluster"
  value       = aws_eks_cluster.this.identity[0].oidc[0].issuer
}

output "cluster_oidc_provider_arn" {
  description = "The ARN of the OIDC provider (for IRSA)"
  value       = var.enable_irsa ? aws_iam_openid_connect_provider.this[0].arn : null
}

output "cluster_ca_certificate" {
  description = "Base64-encoded CA certificate for the cluster"
  value       = aws_eks_cluster.this.certificate_authority[0].data
  sensitive   = true
}

output "kubeconfig" {
  description = "Kubeconfig for accessing the cluster"
  value = templatefile("${path.module}/templates/kubeconfig.tpl", {
    cluster_name    = aws_eks_cluster.this.name
    cluster_endpoint = aws_eks_cluster.this.endpoint
    cluster_ca     = aws_eks_cluster.this.certificate_authority[0].data
  })
  sensitive = true
}

output "node_role_arn" {
  description = "The ARN of the node IAM role"
  value       = aws_iam_role.node.arn
}

output "managed_node_group_names" {
  description = "Names of the managed node groups"
  value       = { for k, v in aws_eks_node_group.managed : k => v.node_group_name }
}

output "eks_addons" {
  description = "Installed EKS add-ons"
  value = {
    vpc_cni   = var.enable_vpc_cni ? try(aws_eks_addon.vpc_cni[0].addon_name, null) : null
    coredns   = var.enable_coredns ? try(aws_eks_addon.coredns[0].addon_name, null) : null
    kube_proxy = var.enable_kube_proxy ? try(aws_eks_addon.kube_proxy[0].addon_name, null) : null
  }
}