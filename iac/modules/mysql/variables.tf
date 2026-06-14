variable "private_subnet_ids" {
  type        = list(string)
  description = "Subnets privadas em pelo menos 2 AZs (exigência do DB subnet group)"
}

variable "sg_rds_id" {}
variable "db_username" { default = "admin" }
variable "db_password" { sensitive = true }
