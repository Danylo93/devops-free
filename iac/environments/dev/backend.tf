# Backend local (padrão para Free Tier).
# Para migrar para S3 remoto, descomente e ajuste:
#
# terraform {
#   backend "s3" {
#     bucket         = "devops-free-tfstate"
#     key            = "dev/terraform.tfstate"
#     region         = "us-east-1"
#     encrypt        = true
#     dynamodb_table = "devops-free-tflock"
#   }
# }

terraform {
  backend "local" {}
}
