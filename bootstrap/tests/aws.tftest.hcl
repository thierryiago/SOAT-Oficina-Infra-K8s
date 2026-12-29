# Testes offline do cenário AWS: sem credenciais nem rede. Exigem o workspace aws (TF_WORKSPACE=aws).
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }
}

variables {
  cloud_provider    = "aws"
  state_bucket_name = null
}

run "cria_o_bucket_da_conta_com_protecoes" {
  command = plan

  assert {
    condition     = aws_s3_bucket.state.bucket == "oficina-tfstate-123456789012"
    error_message = "O bucket da AWS deve ter o ID da conta como sufixo."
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

run "respeita_o_nome_informado" {
  command = plan

  variables {
    state_bucket_name = "oficina-tfstate-outro"
  }

  assert {
    condition     = aws_s3_bucket.state.bucket == "oficina-tfstate-outro"
    error_message = "state_bucket_name deve sobrescrever o nome calculado."
  }
}

run "recusa_localstack_no_workspace_da_aws" {
  command = plan

  variables {
    cloud_provider = "localstack"
  }

  expect_failures = [aws_s3_bucket.state]
}
