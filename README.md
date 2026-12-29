# SOAT-Oficina-Infra-K8s

Tech Challenge SOAT Fase 3. Terraform da rede (VPC e subnets), das roles IAM e do cluster EKS da Oficina. O API Gateway entra na INFRA-4.

Este repositório publica no state `infra-k8s/terraform.tfstate` os outputs consumidos pelos repositórios de banco (`SOAT-Oficina-Infra-DB`), da Lambda (`SOAT-Oficina-Lambda-Auth`) e da aplicação. O mesmo Terraform roda no **LocalStack** (padrão) ou na **AWS Academy**, conforme a variável `cloud_provider` (veja [Ambientes](#ambientes) e [Provedor](#provedor)).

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
| `bootstrap/` | Bucket S3 do state remoto, compartilhado pelos repositórios (veja [Bucket do state](#bucket-do-state)). O state dele é local e não vai para o Git. |
| `backend/localstack.s3.tfbackend` | Backend parcial: bucket `oficina-tfstate-local`, key `infra-k8s/terraform.tfstate` e `use_lockfile = true` |
| `backend/aws.s3.tfbackend.example` | O mesmo para a AWS. Copie para `backend/aws.s3.tfbackend` (não versionado) e informe o bucket |
| `envs/` | Valores de cada ambiente: `localstack.tfvars` e `prod.tfvars` |
| `network.tf` | VPC, subnets públicas e privadas, internet gateway, rotas e security group do cluster |
| `iam.tf` | Roles do cluster EKS e do node group (criadas no LocalStack; `LabRole` na AWS) |
| `eks.tf` | Cluster EKS e node group |
| `outputs.tf` | Contrato consumido pelos outros repositórios |
| `tests/` | Testes offline dos dois ambientes |
| `scripts/kubeconfig.ps1` | Gera o kubeconfig do cluster k3d do LocalStack |

## Ambientes

Há um único ambiente, produção, na AWS Academy. O LocalStack serve ao desenvolvimento local e à validação dos PRs.

| Destino | Valores | Backend | Bucket do state | Cluster | Quando roda |
|---|---|---|---|---|---|
| LocalStack | `envs/localstack.tfvars` | `backend/localstack.s3.tfbackend` | `oficina-tfstate-local` | `oficina-local` | Desenvolvimento e PRs |
| Produção | `envs/prod.tfvars` | `backend/aws.s3.tfbackend` | `oficina-tfstate-<account_id>` | `oficina-prod` | Merge na `main` |

Um `.tfvars` não configura o backend, então use sempre o par da mesma linha: um no `init`, outro no `plan` e no `apply`.

> **Ao trocar de destino na mesma pasta, rode `terraform init -reconfigure` com o backend dele.** Aplicar os valores de um destino sobre o state do outro destruiria recursos.

**Fluxo** (a automação é da INFRA-6):

1. **PR para a `develop` ou a `main`:** `plan` e apply efêmero no LocalStack do runner.
2. **Merge na `main`:** apply em produção, com aprovação no environment `prod` do GitHub.

A RFC de repositórios e branches (RFC-005) ainda não foi publicada. Ela ficará em `docs/rfc/`, no repositório da aplicação, e é acompanhada na [ARQ-3](https://github.com/thierryiago/SOAT-Lil-Golden-Hammer/issues/183).

### Capacidade do node group

| | Instância | Mínimo | Desejado | Máximo |
|---|---|---|---|---|
| LocalStack | `t3.medium` | 1 | 1 | 2 |
| Produção | `t3.medium` | 2 | 2 | 3 |

O HPA da API vai de 1 a 3 réplicas, mas ele cria pods, não nodes, e não há Cluster Autoscaler. Por isso, a folga está na capacidade fixa. Recursos pedidos (requests) no pico do HPA:

| Carga | CPU | Memória |
|---|---|---|
| API (3 × 100m/320Mi) | 300m | 960Mi |
| Mailpit e Job de migrations | 75m | 192Mi |
| Sistema (estimativa) | 450m | 350Mi |
| New Relic, da INFRA-5 (estimativa) | 300m | 600Mi |
| **Total** | **~1,1 vCPU** | **~2,1 GiB** |

Um `t3.medium` tem cerca de 1,9 vCPU e 3,3 GiB alocáveis, então o total cabe em um node. Com dois, o pico sobrevive à perda de um. O terceiro serve só para escalar manualmente.

## Provedor

A variável `cloud_provider`, definida em `envs/`, escolhe o provedor.

| | `localstack` (padrão) | `aws` (Learner Lab) |
|---|---|---|
| Credenciais | `test`/`test`, fixas no provider | Do Learner Lab, pelo ambiente |
| Endpoints | `localstack_endpoint` | Os da AWS |
| IAM | Roles criadas pelo Terraform | `LabRole` existente (o lab não permite criar roles) |
| Backend do state | `backend/localstack.s3.tfbackend` | `backend/aws.s3.tfbackend`, a partir do `.example` |

As diferenças ficam em `providers.tf`, `iam.tf` e `backend/`. Os demais arquivos valem para os dois provedores, inclusive a versão do Kubernetes, que precisa ter suporte padrão na AWS e ser aceita pelo LocalStack.

**Credenciais da AWS:** inicie o Learner Lab, abra **AWS Details > AWS CLI** e cole o bloco em `~/.aws/credentials` (perfil `default`), ou exporte `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` e `AWS_SESSION_TOKEN`. Elas mudam a cada sessão do lab. Nunca as coloque em arquivos do repositório.

**Um state por provedor:** não troque `cloud_provider` sobre um state já aplicado no outro provedor. Ao mudar de provedor na mesma pasta, rode antes o `terraform init -reconfigure` com o backend dele.

## Ordem de execução

### LocalStack

1. **Bootstrap** (uma vez por LocalStack): cria o bucket usado por este repositório, pelo banco e pela Lambda.

   ```bash
   terraform -chdir=bootstrap init
   terraform -chdir=bootstrap apply
   ```

2. **Rede e cluster:**

   ```bash
   terraform init -backend-config=backend/localstack.s3.tfbackend
   terraform plan -var-file=envs/localstack.tfvars
   terraform apply -var-file=envs/localstack.tfvars
   ```

3. **Kubeconfig** (PowerShell, com o ponto na frente):

   ```powershell
   . .\scripts\kubeconfig.ps1
   kubectl get nodes
   ```

4. **Depois deste repositório:** aplicar o banco (`SOAT-Oficina-Infra-DB`) e, em seguida, a Lambda. Os dois leem este state.

Se o container do LocalStack for recriado sem volume, o bucket e o state somem. Nesse caso, repita os passos 1 e 2.

### AWS Academy

Com as [credenciais do lab](#provedor) configuradas:

1. **Bootstrap** (uma vez por conta), no workspace `aws`:

   ```bash
   terraform -chdir=bootstrap init
   terraform -chdir=bootstrap workspace select -or-create aws
   terraform -chdir=bootstrap apply -var="cloud_provider=aws"
   terraform -chdir=bootstrap output -raw state_bucket_name
   ```

2. **Backend:** copie `backend/aws.s3.tfbackend.example` para `backend/aws.s3.tfbackend`, troque o valor de `bucket` pelo output do passo 1 e rode:

   ```bash
   terraform init -reconfigure -backend-config=backend/aws.s3.tfbackend
   ```

3. **Rede e cluster:**

   ```bash
   terraform plan -var-file=envs/prod.tfvars
   terraform apply -var-file=envs/prod.tfvars
   ```

   Os ajustes de rede e EKS para a AWS real são da INFRA-9.

Nos dois provedores, o destroy usa o mesmo `-var-file` e segue a ordem inversa: Lambda, depois banco, depois este repositório. O bucket do state fica de fora.

## Bucket do state

| | LocalStack | AWS Academy |
|---|---|---|
| Nome | `oficina-tfstate-local` | `oficina-tfstate-<account_id>` |
| Workspace do `bootstrap/` | `default` | `aws` |

O bucket tem versionamento, criptografia SSE-S3 e bloqueio de acesso público.

> **O bucket da AWS não é destruído entre sessões do lab, porque o state mora lá.** Destrua a rede, o cluster, o banco e a Lambda ao fim da demo, mas nunca o bucket: sem o state, o Terraform perde o controle do que criou. O `prevent_destroy` recusa um `destroy` do `bootstrap/`. Só é preciso refazer o bootstrap em uma conta nova ou depois de um reset do lab.

**Um workspace por provedor:** o state do `bootstrap/` é local, e o workspace separa o de cada provedor. O `plan` falha se o workspace não combinar com `cloud_provider`. Os workspaces valem só para o `bootstrap/`: na raiz, o bucket já separa os states.

**Uso nos outros repositórios:** o output `state_bucket_name` é o valor de `bucket` no `backend/aws.s3.tfbackend` de cada repositório. No banco, ele também vai na variável `network_state_bucket`. Todos usam o mesmo bucket, cada um com sua key:

| Repositório | Key |
|---|---|
| Este | `infra-k8s/terraform.tfstate` |
| `SOAT-Oficina-Infra-DB` | `infra-db/terraform.tfstate` |
| `SOAT-Oficina-Lambda-Auth` | `lambda-auth/terraform.tfstate` (proposta, a confirmar na LAMBDA-9) |

O nome do bucket contém o ID da conta. Não o coloque em arquivos versionados, PRs ou issues.

**State do bootstrap perdido:** ele fica só na máquina de quem o aplicou. Se ele sumir, ou se outra pessoa precisar dele, importe o bucket existente no workspace `aws` em vez de recriá-lo:

```bash
export TF_VAR_cloud_provider=aws   # PowerShell: $env:TF_VAR_cloud_provider = "aws"
terraform -chdir=bootstrap workspace select -or-create aws
terraform -chdir=bootstrap import aws_s3_bucket.state <bucket>
terraform -chdir=bootstrap import aws_s3_bucket_versioning.state <bucket>
terraform -chdir=bootstrap import aws_s3_bucket_server_side_encryption_configuration.state <bucket>
terraform -chdir=bootstrap import aws_s3_bucket_public_access_block.state <bucket>
```

Depois, remova a variável de ambiente.

## Validação

```bash
terraform fmt -check -recursive
terraform init -backend=false && terraform validate
terraform -chdir=bootstrap init -backend=false && terraform -chdir=bootstrap validate
```

Se a pasta já estiver inicializada com o backend, use um `TF_DATA_DIR` temporário para o `init -backend=false`.

### Testes offline

Rodam sem credenciais nem rede. Na raiz, cada ambiente é testado com o próprio `.tfvars`:

```powershell
terraform test "-var-file=envs/localstack.tfvars" "-filter=tests\localstack.tftest.hcl"
terraform test "-var-file=envs/prod.tfvars" "-filter=tests\prod.tftest.hcl"
```

No `bootstrap/`, cada arquivo roda no workspace do seu provedor:

```powershell
cd bootstrap
terraform test "-filter=tests\localstack.tftest.hcl"
$env:TF_WORKSPACE = "aws"
terraform test "-filter=tests\aws.tftest.hcl"
Remove-Item Env:TF_WORKSPACE
```

No Linux, use `/` no `-filter`. Confira se o número de testes é maior que zero: com um caminho que não existe, o comando termina com `Success! 0 passed`.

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
| `localstack_endpoint` | Endpoint do LocalStack (`null` na AWS) | Scripts e CD |

> `cluster_security_group_id` ainda exporta o SG adicional da Fase 2. Na AWS real, os nodes do managed node group recebem o SG gerenciado pelo EKS. A troca é feita na INFRA-9.

## Dockerfile

Não se aplica. Este repositório contém apenas Terraform e scripts, que rodam pela CLI ou no runner do CI. Não há aplicação para empacotar nem imagem para publicar.
