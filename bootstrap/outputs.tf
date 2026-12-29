output "state_bucket_name" {
  description = "Bucket do state remoto: valor de \"bucket\" no backend/aws.s3.tfbackend dos repositórios de infraestrutura, banco e Lambda, e de network_state_bucket no banco"
  value       = aws_s3_bucket.state.bucket
}
