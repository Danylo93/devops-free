variable "vpc_id" {}

variable "public_subnet_ids" {
  type        = list(string)
  description = "Subnets públicas em pelo menos 2 AZs (exigência do ALB)"
}

variable "sg_alb_id" {}

variable "node_ids" {
  type        = list(string)
  description = "IDs das instâncias EC2 k3s para registrar como backends"
}
