resource "aws_db_subnet_group" "this" {
  name       = "k3s-mysql-subnet-group"
  subnet_ids = var.private_subnet_ids
  tags = { Name = "k3s-mysql-subnet-group" }
}

resource "aws_db_instance" "this" {
  identifier        = "k3s-mysql"
  engine            = "mysql"
  engine_version    = "8.0"
  instance_class    = "db.t3.micro"
  allocated_storage = 20
  storage_type      = "gp2"

  db_name  = "appdb"
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.sg_rds_id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period = 0
  skip_final_snapshot     = true

  tags = { Name = "k3s-mysql" }
}
