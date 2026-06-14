variable "region" { default = "us-east-1" }
variable "key_name" {}
variable "worker_count" { default = 0 }
variable "k3s_token" { sensitive = true }
