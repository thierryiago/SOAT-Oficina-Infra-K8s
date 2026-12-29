terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.69"
    }
  }

  # Configuração parcial, no mesmo formato do SOAT-Oficina-Infra-DB: o bucket e o endpoint ficam em backend/.
  # terraform init -backend-config=backend/<localstack ou aws>.s3.tfbackend
  backend "s3" {}
}
