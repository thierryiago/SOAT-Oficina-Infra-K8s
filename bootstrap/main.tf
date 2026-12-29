# Bootstrap do backend remoto: roda uma vez por provedor, com state local (não versionado).
data "aws_caller_identity" "current" {
  count = local.is_localstack ? 0 : 1
}

locals {
  # O nome de um bucket S3 é único entre todas as contas da AWS, daí o ID da conta como sufixo.
  state_bucket_name = coalesce(
    var.state_bucket_name,
    local.is_localstack ? "oficina-tfstate-local" : "oficina-tfstate-${data.aws_caller_identity.current[0].account_id}"
  )

  # O state deste diretório é local. Sem um workspace por provedor, trocar a flag faria o Terraform procurar o
  # bucket de um provedor no outro e perder o registro dele.
  expected_workspace = local.is_localstack ? "default" : "aws"
}

resource "aws_s3_bucket" "state" {
  bucket = local.state_bucket_name

  lifecycle {
    # Sem isto, um destroy removeria as proteções abaixo antes de falhar no bucket não vazio.
    prevent_destroy = true

    precondition {
      condition     = terraform.workspace == local.expected_workspace
      error_message = "Com cloud_provider = \"${var.cloud_provider}\", use o workspace \"${local.expected_workspace}\": terraform workspace select -or-create ${local.expected_workspace}"
    }
  }
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket = aws_s3_bucket.state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}
