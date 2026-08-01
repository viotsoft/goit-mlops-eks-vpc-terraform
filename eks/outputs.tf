output "cluster_name" {
  description = "Імʼя EKS-кластера"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint Kubernetes API"
  value       = module.eks.cluster_endpoint
}

output "cluster_version" {
  description = "Версія Kubernetes control plane"
  value       = module.eks.cluster_version
}

output "cluster_security_group_id" {
  description = "Security group, створений для control plane"
  value       = module.eks.cluster_security_group_id
}

output "cluster_certificate_authority_data" {
  description = "CA-сертифікат кластера (base64)"
  value       = module.eks.cluster_certificate_authority_data
  sensitive   = true
}

output "oidc_provider_arn" {
  description = "ARN IAM OIDC-провайдера (потрібен для IRSA)"
  value       = module.eks.oidc_provider_arn
}

output "eks_managed_node_groups" {
  description = "Створені managed node group-и"
  value       = keys(module.eks.eks_managed_node_groups)
}

output "vpc_id_from_remote_state" {
  description = "VPC ID, отриманий з VPC-state через terraform_remote_state"
  value       = local.vpc_id
}

output "node_subnet_ids" {
  description = "Підмережі, у яких створені worker nodes"
  value       = local.node_subnets
}

output "update_kubeconfig_command" {
  description = "Готова команда для підключення kubectl до кластера"
  value       = "aws eks --region ${var.region} update-kubeconfig --name ${module.eks.cluster_name} --profile ${var.profile}"
}
