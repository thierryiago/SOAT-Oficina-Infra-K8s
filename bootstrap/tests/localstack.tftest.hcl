# Testes offline do cenário LocalStack: sem credenciais nem rede. Rodam no workspace default.
mock_provider "aws" {}

variables {
  cloud_provider    = "localstack"
  state_bucket_name = null
}

run "cria_o_bucket_do_localstack_com_protecoes" {
  command = plan

  assert {
    condition     = aws_s3_bucket.state.bucket == "oficina-tfstate-local"
    error_message = "O bucket do LocalStack deve ser oficina-tfstate-local."
  }

  assert {
    condition     = aws_s3_bucket_versioning.state.versioning_configuration[0].status == "Enabled"
    error_message = "O versionamento do bucket deve estar ligado."
  }

  assert {
    condition     = one(one(aws_s3_bucket_server_side_encryption_configuration.state.rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256"
    error_message = "O bucket deve usar SSE-S3 (AES256)."
  }

  assert {
    condition = alltrue([
      aws_s3_bucket_public_access_block.state.block_public_acls,
      aws_s3_bucket_public_access_block.state.block_public_policy,
      aws_s3_bucket_public_access_block.state.ignore_public_acls,
      aws_s3_bucket_public_access_block.state.restrict_public_buckets,
    ])
    error_message = "Os quatro bloqueios de acesso público devem estar ligados."
  }
}

run "recusa_aws_no_workspace_do_localstack" {
  command = plan

  variables {
    cloud_provider = "aws"
  }

  expect_failures = [aws_s3_bucket.state]
}

run "recusa_provedor_desconhecido" {
  command = plan

  variables {
    cloud_provider = "azure"
  }

  expect_failures = [var.cloud_provider]
}
