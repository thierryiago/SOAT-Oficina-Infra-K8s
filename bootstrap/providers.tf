locals {
  is_localstack = var.cloud_provider == "localstack"
}

provider "aws" {
  region = var.aws_region

  # Mesmo padrão do providers.tf da raiz. AWS Academy: null faz o provider usar as credenciais do Learner Lab
  # (variáveis AWS_* ou ~/.aws/credentials).
  access_key                  = local.is_localstack ? "test" : null
  secret_key                  = local.is_localstack ? "test" : null
  s3_use_path_style           = local.is_localstack
  skip_credentials_validation = local.is_localstack
  skip_metadata_api_check     = local.is_localstack
  skip_requesting_account_id  = local.is_localstack

  # Com "aws", nenhum endpoint customizado.
  dynamic "endpoints" {
    for_each = local.is_localstack ? [var.localstack_endpoint] : []

    content {
      s3  = endpoints.value
      sts = endpoints.value
    }
  }
}
