module "network" {
  source = "../../modules/network"

  vpc_cidr              = var.vpc_cidr
  public_subnet_cidr_1  = var.public_subnet_cidr_1
  public_subnet_cidr_2  = var.public_subnet_cidr_2
  private_subnet_cidr_1 = var.private_subnet_cidr_1
  private_subnet_cidr_2 = var.private_subnet_cidr_2
}

module "compute" {
  source = "../../modules/compute"

  public_subnet_id = module.network.public_subnet_1_id
  sg_ec2_id        = module.network.sg_ec2_id
  key_name         = var.key_name
  worker_count     = var.worker_count
  k3s_token        = var.k3s_token
}

module "mysql" {
  source = "../../modules/mysql"

  private_subnet_ids = [module.network.private_subnet_1_id, module.network.private_subnet_2_id]
  sg_rds_id          = module.network.sg_rds_id
  db_username        = var.db_username
  db_password        = var.db_password
}

module "ecr" {
  source = "../../modules/ecr"
}

module "loadbalancer" {
  source = "../../modules/loadbalancer"

  vpc_id            = module.network.vpc_id
  public_subnet_ids = [module.network.public_subnet_1_id, module.network.public_subnet_2_id]
  sg_alb_id         = module.network.sg_alb_id
  node_ids          = module.compute.all_node_ids
}
