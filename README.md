# SOAT-Oficina-Infra-K8s

Tech Challenge SOAT Fase 3. Terraform da rede (VPC e subnets), das roles IAM e do cluster EKS da Oficina. O API Gateway entra na INFRA-4.

Este repositório publica no state `infra-k8s/terraform.tfstate` os outputs consumidos pelos repositórios de banco (`SOAT-Oficina-Infra-DB`), da Lambda (`SOAT-Oficina-Lambda-Auth`) e da aplicação. Por enquanto, tudo roda no **LocalStack**. A escolha de provedor (LocalStack ou AWS Academy) chega na INFRA-2.

> README mínimo da INFRA-1. A versão completa é a INFRA-7.

## Pré-requisitos

- Terraform ≥ 1.10, Docker e `kubectl`.
- LocalStack em `http://localhost:4566`, com:
  - a faixa `4510-4559` publicada;
  - o socket do Docker montado, porque o EKS sobe um cluster k3d em containers vizinhos;
  - `LOCALSTACK_AUTH_TOKEN` definido.

```powershell
docker run -d --name localstack -p 4566:4566 -p 4510-4559:4510-4559 -e LOCALSTACK_AUTH_TOKEN=$env:LOCALSTACK_AUTH_TOKEN -v /var/run/docker.sock:/var/run/docker.sock -v localstack-data:/var/lib/localstack localstack/localstack
```

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `bootstrap/` | Bucket S3 versionado do state remoto, compartilhado pelos repositórios. O state dele é local e não é versionado. |
| `backend/localstack.s3.tfbackend` | Backend parcial: bucket `oficina-tfstate-local`, key `infra-k8s/terraform.tfstate` e `use_lockfile = true` |
| `network.tf` | VPC, subnets públicas e privadas, internet gateway, rotas e security group do cluster |
| `iam.tf` | Roles do cluster EKS e do node group |
| `eks.tf` | Cluster EKS e node group |
| `outputs.tf` | Contrato consumido pelos outros repositórios |
| `scripts/kubeconfig.ps1` | Gera o kubeconfig do cluster k3d do LocalStack |

## Ordem de execução

1. **Bootstrap** (uma vez por LocalStack): cria o bucket usado por este repositório, pelo banco e pela Lambda.

   ```bash
   terraform -chdir=bootstrap init
   terraform -chdir=bootstrap apply
   ```

2. **Rede e cluster:**

   ```bash
   cp terraform.tfvars.example terraform.tfvars   # opcional
   terraform init -backend-config=backend/localstack.s3.tfbackend
   terraform plan
   terraform apply
   ```

3. **Kubeconfig** (PowerShell, com o ponto na frente):

   ```powershell
   . .\scripts\kubeconfig.ps1
   kubectl get nodes
   ```

4. **Depois deste repositório:** aplicar o banco (`SOAT-Oficina-Infra-DB`) e, em seguida, a Lambda. Os dois leem este state.

Se o container do LocalStack for recriado sem volume, o bucket e o state somem. Nesse caso, repita o passo 1 (apague antes `bootstrap/terraform.tfstate*`) e o passo 2. O destroy segue a ordem inversa: Lambda, depois banco, depois este repositório.

## Validação

```bash
terraform fmt -check -recursive
terraform init -backend=false && terraform validate
terraform -chdir=bootstrap init -backend=false && terraform -chdir=bootstrap validate
```

Se a pasta já estiver inicializada com o backend, use um `TF_DATA_DIR` temporário para o `init -backend=false`.

## Contrato de outputs

Os consumidores leem estes outputs via `terraform_remote_state` (backend `s3`, key `infra-k8s/terraform.tfstate`). **Os nomes são contrato:** renomear ou remover um output exige ajustar os repositórios que o consomem.

| Output | Descrição | Consumidores |
|---|---|---|
| `vpc_id` | ID da VPC | Banco, Lambda |
| `public_subnet_ids` | Subnets públicas (nodes) | API Gateway/VPC Link (INFRA-4) |
| `private_subnet_ids` | Subnets privadas | Banco (subnet group), Lambda (ENIs) |
| `cluster_security_group_id` | SG do cluster, liberado na porta 5432 do banco | Banco |
| `cluster_name` | Nome do cluster EKS | Kubeconfig, CD da aplicação |
| `cluster_endpoint` | Endpoint da API do cluster | Providers `kubernetes`/`helm` |
| `aws_region` | Região | Scripts e CD |
| `environment` | Ambiente | Scripts e CD |
| `localstack_endpoint` | Endpoint do LocalStack | Scripts e CD |

> `cluster_security_group_id` ainda exporta o SG adicional da Fase 2. Na AWS real, os nodes do managed node group recebem o SG gerenciado pelo EKS. A troca é feita na INFRA-9.

## Dockerfile

Não se aplica. Este repositório contém apenas Terraform e scripts, que rodam pela CLI ou no runner do CI. Não há aplicação para empacotar nem imagem para publicar.
