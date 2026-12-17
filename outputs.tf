# Contrato deste state (key infra-k8s/terraform.tfstate), lido via terraform_remote_state pelos repositórios
# de banco (SOAT-Oficina-Infra-DB), da Lambda (SOAT-Oficina-Lambda-Auth) e pelo CD da aplicação.
# Os nomes não podem ser renomeados ou removidos sem ajustar os consumidores.

# --- Rede ---

output "vpc_id" {
  description = "ID da VPC (consumido pelo banco e pela Lambda)"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs das subnets públicas, onde ficam os nodes"
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas (subnet group do banco e ENIs da Lambda)"
  value       = aws_subnet.private[*].id
}

# Valor da Fase 2: SG adicional do cluster. Na AWS real os nodes do managed node group recebem o SG gerenciado
# pelo EKS (aws_eks_cluster.main.vpc_config[0].cluster_security_group_id); a troca é feita na INFRA-9 (#9).
output "cluster_security_group_id" {
  description = "ID do security group do cluster, origem liberada na porta 5432 do banco"
  value       = aws_security_group.eks_cluster.id
}

# --- Cluster ---

output "cluster_name" {
  description = "Nome do cluster EKS (kubeconfig e CD da aplicação)"
  value       = aws_eks_cluster.main.name
}

output "cluster_endpoint" {
  description = "Endpoint da API do cluster EKS"
  value       = aws_eks_cluster.main.endpoint
}

# --- Ambiente ---

output "aws_region" {
  description = "Região AWS em uso"
  value       = var.aws_region
}

output "environment" {
  description = "Ambiente em uso"
  value       = var.environment
}

output "localstack_endpoint" {
  description = "Endpoint do LocalStack (null com cloud_provider = \"aws\")"
  value       = local.localstack_endpoint
}
