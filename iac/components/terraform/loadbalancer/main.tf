data "terraform_remote_state" "network" {
  backend = "local"
  config  = { path = "${path.root}/../network/terraform.tfstate.d/${terraform.workspace}/terraform.tfstate" }
}

data "terraform_remote_state" "compute" {
  backend = "local"
  config  = { path = "${path.root}/../compute/terraform.tfstate.d/${terraform.workspace}/terraform.tfstate" }
}

locals {
  net     = data.terraform_remote_state.network.outputs
  compute = data.terraform_remote_state.compute.outputs
}

resource "aws_lb" "this" {
  name               = "k3s-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [local.net.sg_alb_id]
  subnets            = [local.net.public_subnet_1_id, local.net.public_subnet_2_id]
  tags               = { Name = "k3s-alb" }
}

resource "aws_lb_target_group" "http" {
  name     = "k3s-http"
  port     = 80
  protocol = "HTTP"
  vpc_id   = local.net.vpc_id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200-404"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 30
  }

  tags = { Name = "k3s-http-tg" }
}

resource "aws_lb_target_group_attachment" "nodes" {
  count            = length(local.compute.all_node_ids)
  target_group_arn = aws_lb_target_group.http.arn
  target_id        = local.compute.all_node_ids[count.index]
  port             = 80
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.http.arn
  }
}
