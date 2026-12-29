# Testes offline de produção: sem credenciais nem rede. Os valores vêm de envs/prod.tfvars (-var-file).
mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = {
      names = ["us-east-1a", "us-east-1b", "us-east-1c"]
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}"
    }
  }

  mock_data "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/LabRole"
    }
  }
}

run "usa_a_lab_role_sem_criar_roles" {
  command = plan

  assert {
    condition     = length(aws_iam_role.eks_cluster) == 0 && length(aws_iam_role.eks_node) == 0
    error_message = "O Learner Lab não permite criar roles: nenhuma deve ser criada."
  }

  assert {
    condition     = length(aws_iam_role_policy_attachment.eks_cluster) == 0 && length(aws_iam_role_policy_attachment.eks_node) == 0
    error_message = "Nenhuma policy deve ser anexada em produção."
  }

  assert {
    condition = alltrue([
      aws_eks_cluster.main.role_arn == data.aws_iam_role.lab[0].arn,
      aws_eks_node_group.main.node_role_arn == data.aws_iam_role.lab[0].arn,
    ])
    error_message = "Cluster e nodes devem usar a LabRole."
  }
}

run "nomeia_e_dimensiona_a_producao" {
  command = plan

  assert {
    condition     = output.environment == "prod" && aws_eks_cluster.main.name == "oficina-prod"
    error_message = "O cluster de produção deve se chamar oficina-prod."
  }

  assert {
    condition     = one(aws_eks_node_group.main.instance_types) == "t3.medium"
    error_message = "Os nodes de produção devem ser t3.medium."
  }

  assert {
    condition = alltrue([
      aws_eks_node_group.main.scaling_config[0].min_size == 2,
      aws_eks_node_group.main.scaling_config[0].desired_size == 2,
      aws_eks_node_group.main.scaling_config[0].max_size == 3,
    ])
    error_message = "O node group de produção deve ter min 2, desired 2 e max 3."
  }

  assert {
    condition     = output.localstack_endpoint == null
    error_message = "Produção não pode ter endpoint do LocalStack."
  }
}

run "recusa_minimo_acima_do_desejado" {
  command = plan

  variables {
    node_min_size = 3
  }

  expect_failures = [var.node_desired_size]
}

run "recusa_desejado_acima_do_maximo" {
  command = plan

  variables {
    node_desired_size = 4
  }

  expect_failures = [var.node_desired_size]
}
