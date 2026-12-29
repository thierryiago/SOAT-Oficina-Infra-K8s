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

variable "state_bucket_name" {
  description = "Sobrescreve o nome do bucket do state. Com null: oficina-tfstate-local (LocalStack) ou oficina-tfstate-<account_id> (AWS)"
  type        = string
  default     = null
}
