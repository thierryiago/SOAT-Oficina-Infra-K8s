# Produção, na AWS Academy (Learner Lab): cluster oficina-prod.
# Backend correspondente: backend/aws.s3.tfbackend (copie do .example e informe o bucket)
#   terraform init -reconfigure -backend-config=backend/aws.s3.tfbackend
#   terraform plan -var-file=envs/prod.tfvars
# As credenciais vêm das variáveis AWS_* ou de ~/.aws/credentials. Nunca as coloque neste arquivo.
cloud_provider = "aws"
aws_region     = "us-east-1"
project        = "oficina"
environment    = "prod"

# Não há Cluster Autoscaler: o HPA cria pods, não nodes, então a folga está na capacidade fixa (desired).
# No pico do HPA (3 réplicas), aplicação, sistema e New Relic pedem cerca de 1,1 vCPU e 2,1 GiB, e cabem em um
# t3.medium (~1,9 vCPU e ~3,3 GiB alocáveis). Com dois nodes, o pico sobrevive à perda de um.
# O terceiro (max) é só para escalar manualmente.
node_instance_type = "t3.medium"
node_min_size      = 2
node_desired_size  = 2
node_max_size      = 3
