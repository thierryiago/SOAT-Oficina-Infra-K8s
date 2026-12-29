variable "cloud_provider" {
  description = "Provedor de destino: \"localstack\" (desenvolvimento e homologação da infra) ou \"aws\" (AWS Academy)"
  type        = string
  default     = "localstack"

  validation {
    condition     = contains(["localstack", "aws"], var.cloud_provider)
    error_message = "cloud_provider deve ser \"localstack\" ou \"aws\"."
  }
}

variable "localstack_endpoint" {
  description = "Endpoint do LocalStack (ignorado com cloud_provider = \"aws\")"
  type        = string
  default     = "http://localhost:4566"
}

variable "aws_region" {
  description = "Região AWS"
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Nome do projeto (tag Project)"
  type        = string
  default     = "oficina"
}

variable "environment" {
  description = "Nome do ambiente (tag Environment)"
  type        = string
  default     = "local"
}

variable "vpc_cidr" {
  description = "CIDR da VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "kubernetes_version" {
  description = "Versão do Kubernetes do cluster EKS: precisa estar no suporte padrão da AWS e ser aceita pelo LocalStack"
  type        = string
  default     = "1.36"
}

variable "node_instance_type" {
  description = "Tipo de instância do node group"
  type        = string
  default     = "t3.medium"
}

variable "node_min_size" {
  description = "Mínimo de nodes"
  type        = number
  default     = 2
}

variable "node_desired_size" {
  description = "Quantidade desejada de nodes"
  type        = number
  default     = 2

  validation {
    condition     = var.node_min_size <= var.node_desired_size && var.node_desired_size <= var.node_max_size
    error_message = "Os tamanhos do node group devem seguir node_min_size <= node_desired_size <= node_max_size."
  }
}

variable "node_max_size" {
  description = "Máximo de nodes"
  type        = number
  default     = 4
}
