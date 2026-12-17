locals {
  is_localstack       = var.cloud_provider == "localstack"
  localstack_endpoint = local.is_localstack ? var.localstack_endpoint : null
}

provider "aws" {
  region = var.aws_region

  # LocalStack: credenciais fictícias e validações desligadas.
  # AWS Academy: null faz o provider usar a cadeia padrão de credenciais, com as do Learner Lab nas variáveis
  # AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY e AWS_SESSION_TOKEN ou em ~/.aws/credentials.
  access_key                  = local.is_localstack ? "test" : null
  secret_key                  = local.is_localstack ? "test" : null
  s3_use_path_style           = local.is_localstack
  skip_credentials_validation = local.is_localstack
  skip_metadata_api_check     = local.is_localstack
  skip_requesting_account_id  = local.is_localstack

  # Com "aws", nenhum endpoint customizado.
  dynamic "endpoints" {
    for_each = local.is_localstack ? [local.localstack_endpoint] : []

    content {
      s3  = endpoints.value
      ec2 = endpoints.value
      eks = endpoints.value
      iam = endpoints.value
      sts = endpoints.value
    }
  }

  default_tags {
    tags = {
      Project     = var.project
      Environment = var.environment
    }
  }
}
