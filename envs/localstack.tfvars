# LocalStack: desenvolvimento local e apply efêmero dos PRs.
# Backend correspondente: backend/localstack.s3.tfbackend
#   terraform init -reconfigure -backend-config=backend/localstack.s3.tfbackend
#   terraform plan -var-file=envs/localstack.tfvars
cloud_provider      = "localstack"
localstack_endpoint = "http://localhost:4566"
aws_region          = "us-east-1"
project             = "oficina"
environment         = "local"

# Os nodes são containers k3d: um basta para validar o Terraform e deixa o apply mais leve.
node_instance_type = "t3.medium"
node_min_size      = 1
node_desired_size  = 1
node_max_size      = 2
