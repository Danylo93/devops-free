data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags                 = { Name = "k3s-vpc" }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.this.id
  tags   = { Name = "k3s-igw" }
}

resource "aws_subnet" "public_1" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidr_1
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true
  tags                    = { Name = "k3s-public-1" }
}

resource "aws_subnet" "public_2" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidr_2
  availability_zone       = data.aws_availability_zones.available.names[1]
  map_public_ip_on_launch = true
  tags                    = { Name = "k3s-public-2" }
}

resource "aws_subnet" "private_1" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_subnet_cidr_1
  availability_zone = data.aws_availability_zones.available.names[0]
  tags              = { Name = "k3s-private-1" }
}

resource "aws_subnet" "private_2" {
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_subnet_cidr_2
  availability_zone = data.aws_availability_zones.available.names[1]
  tags              = { Name = "k3s-private-2" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
  tags = { Name = "k3s-public-rt" }
}

resource "aws_route_table_association" "public_1" {
  subnet_id      = aws_subnet.public_1.id
  route_table_id = aws_route_table.public.id
}

resource "aws_route_table_association" "public_2" {
  subnet_id      = aws_subnet.public_2.id
  route_table_id = aws_route_table.public.id
}

# SG do ALB: aceita HTTP/HTTPS da internet
resource "aws_security_group" "alb" {
  name   = "k3s-alb-sg"
  vpc_id = aws_vpc.this.id

  ingress {
    protocol    = "tcp"
    from_port   = 80
    to_port     = 80
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    protocol    = "tcp"
    from_port   = 443
    to_port     = 443
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "k3s-alb-sg" }
}

# SG dos nós EC2 k3s
resource "aws_security_group" "ec2" {
  name   = "k3s-nodes-sg"
  vpc_id = aws_vpc.this.id

  ingress {
    protocol    = "tcp"
    from_port   = 22
    to_port     = 22
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTP/HTTPS vindo do ALB
  ingress {
    protocol        = "tcp"
    from_port       = 80
    to_port         = 80
    security_groups = [aws_security_group.alb.id]
  }

  ingress {
    protocol        = "tcp"
    from_port       = 443
    to_port         = 443
    security_groups = [aws_security_group.alb.id]
  }

  # kubectl API (acesso externo para CI/CD e dev)
  ingress {
    protocol    = "tcp"
    from_port   = 6443
    to_port     = 6443
    cidr_blocks = ["0.0.0.0/0"]
  }

  # ArgoCD UI (NodePort 30808)
  ingress {
    protocol    = "tcp"
    from_port   = 30808
    to_port     = 30808
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Monitoring NodePorts: Grafana (30300), VictoriaMetrics (30909), AlertManager (30093)
  ingress {
    protocol    = "tcp"
    from_port   = 30093
    to_port     = 30093
    cidr_blocks = ["0.0.0.0/0"]
    description = "AlertManager"
  }

  ingress {
    protocol    = "tcp"
    from_port   = 30300
    to_port     = 30300
    cidr_blocks = ["0.0.0.0/0"]
    description = "Grafana"
  }

  ingress {
    protocol    = "tcp"
    from_port   = 30909
    to_port     = 30909
    cidr_blocks = ["0.0.0.0/0"]
    description = "VictoriaMetrics"
  }

  # kubelet entre nós k3s
  ingress {
    protocol  = "tcp"
    from_port = 10250
    to_port   = 10250
    self      = true
  }

  # flannel VXLAN entre nós k3s
  ingress {
    protocol  = "udp"
    from_port = 8472
    to_port   = 8472
    self      = true
  }

  egress {
    protocol    = "-1"
    from_port   = 0
    to_port     = 0
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "k3s-nodes-sg" }
}

# SG do RDS: aceita MySQL apenas dos nós k3s
resource "aws_security_group" "rds" {
  name   = "k3s-rds-sg"
  vpc_id = aws_vpc.this.id

  ingress {
    protocol        = "tcp"
    from_port       = 3306
    to_port         = 3306
    security_groups = [aws_security_group.ec2.id]
  }

  tags = { Name = "k3s-rds-sg" }
}
