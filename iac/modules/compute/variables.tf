variable "public_subnet_id" {}
variable "sg_ec2_id" {}
variable "key_name" {}

variable "worker_count" {
  default     = 0
  description = "0 = single-node Free Tier. Cada worker adiciona 1 t2.micro e consome horas do Free Tier."
}

variable "k3s_token" {
  sensitive   = true
  description = "Token do cluster k3s. Gere com: openssl rand -hex 16"
}
