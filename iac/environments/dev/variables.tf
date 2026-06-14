variable "region" { default = "us-east-1" }

variable "vpc_cidr"              { default = "10.0.0.0/16" }
variable "public_subnet_cidr_1"  { default = "10.0.1.0/24" }
variable "public_subnet_cidr_2"  { default = "10.0.3.0/24" }
variable "private_subnet_cidr_1" { default = "10.0.2.0/24" }
variable "private_subnet_cidr_2" { default = "10.0.4.0/24" }

variable "key_name" {
  description = "Nome do EC2 Key Pair já criado no Console AWS"
}

variable "worker_count" {
  default     = 0
  description = "Workers k3s extras. 0 = single-node Free Tier (750 h/mês p/ t3.micro)"
}

variable "k3s_token" {
  sensitive   = true
  description = "Token do cluster k3s. Gere com: openssl rand -hex 16"
}

variable "db_username" { default = "admin" }

variable "db_password" {
  sensitive   = true
  description = "Senha do RDS MySQL (mín. 8 chars)"
}
