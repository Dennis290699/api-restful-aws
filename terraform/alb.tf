# ==========================================
# APPLICATION LOAD BALANCER (PUBLICO EN >= 2 AZs)
# ==========================================
resource "aws_lb" "alb" {
  name               = "${var.project_name}-alb-${var.iniciales}"
  internal           = false
  load_balancer_type = "application"
  ip_address_type    = "ipv4"
  security_groups    = [aws_security_group.sg_alb.id]
  subnets            = local.eligible_subnet_ids

  tags = {
    Name = "${var.project_name}-alb-${var.iniciales}"
  }
}

# ==========================================
# TARGET GROUP (PUERTO 8080 + HEALTH CHECK /q/health/ready)
# ==========================================
resource "aws_lb_target_group" "api" {
  name                          = "${var.project_name}-tg-${var.iniciales}"
  port                          = var.api_port
  protocol                      = "HTTP"
  protocol_version              = "HTTP1"
  target_type                   = "instance"
  vpc_id                        = data.aws_vpc.default.id
  load_balancing_algorithm_type = "round_robin"

  health_check {
    enabled             = true
    protocol            = "HTTP"
    port                = tostring(var.api_port)
    path                = "/q/health/ready"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    matcher             = "200"
  }

  tags = {
    Name = "${var.project_name}-tg-${var.iniciales}"
  }
}

resource "aws_lb_target_group_attachment" "api" {
  count            = var.instance_count
  target_group_arn = aws_lb_target_group.api.arn
  target_id        = aws_instance.api[count.index].id
  port             = var.api_port
}

# ==========================================
# LISTENER HTTP (PUERTO 80 -> TARGET GROUP)
# ==========================================
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.api.arn
  }
}
