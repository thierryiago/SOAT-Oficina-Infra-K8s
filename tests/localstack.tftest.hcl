# Testes offline do LocalStack: sem credenciais nem rede. Os valores vêm de envs/localstack.tfvars (-var-file).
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
}

run "cria_as_roles_do_cluster_e_dos_nodes" {
  command = plan

  assert {
    condition     = length(aws_iam_role.eks_cluster) == 1 && length(aws_iam_role.eks_node) == 1
    error_message = "No LocalStack, as roles são criadas pelo Terraform."
  }
}

run "nomeia_e_dimensiona_o_localstack" {
  command = plan

  assert {
    condition     = output.environment == "local" && aws_eks_cluster.main.name == "oficina-local"
    error_message = "O cluster do LocalStack deve se chamar oficina-local."
  }

  assert {
    condition = alltrue([
      aws_eks_node_group.main.scaling_config[0].min_size == 1,
      aws_eks_node_group.main.scaling_config[0].desired_size == 1,
      aws_eks_node_group.main.scaling_config[0].max_size == 2,
    ])
    error_message = "O node group do LocalStack deve ter min 1, desired 1 e max 2."
  }

  assert {
    condition     = output.localstack_endpoint == "http://localhost:4566"
    error_message = "O endpoint do LocalStack deve ser exportado."
  }
}
