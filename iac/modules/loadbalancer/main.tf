resource "aws_lb" "this" {
  name               = "k3s-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.sg_alb_id]
  subnets            = var.public_subnet_ids
  tags = { Name = "k3s-alb" }
}

resource "aws_lb_target_group" "http" {
  name     = "k3s-http"
  port     = 80
  protocol = "HTTP"
  vpc_id   = var.vpc_id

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
  count            = length(var.node_ids)
  target_group_arn = aws_lb_target_group.http.arn
  target_id        = var.node_ids[count.index]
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
