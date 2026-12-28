# ==========================================
# 1. SECURITY GROUPS INDEPENDIENTES (ALB, EC2, RDS)
# ==========================================
resource "aws_security_group" "sg_alb" {
  name        = "${var.project_name}-sg-alb-${var.iniciales}"
  description = "Security Group para el Application Load Balancer"
  vpc_id      = data.aws_vpc.default.id

  tags = {
    Name = "${var.project_name}-sg-alb-${var.iniciales}"
  }
}

resource "aws_security_group" "sg_ec2" {
  name        = "${var.project_name}-sg-ec2-${var.iniciales}"
  description = "Security Group para las instancias EC2 de la API Quarkus"
  vpc_id      = data.aws_vpc.default.id

  tags = {
    Name = "${var.project_name}-sg-ec2-${var.iniciales}"
  }
}

resource "aws_security_group" "sg_rds" {
  name        = "${var.project_name}-sg-rds-${var.iniciales}"
  description = "Security Group para Amazon RDS PostgreSQL"
  vpc_id      = data.aws_vpc.default.id

  tags = {
    Name = "${var.project_name}-sg-rds-${var.iniciales}"
  }
}

# ==========================================
# 2. REGLAS SG ALB
# ==========================================
resource "aws_vpc_security_group_ingress_rule" "alb_entrada_http" {
  security_group_id = aws_security_group.sg_alb.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  description       = "Permitir trafico HTTP publico hacia el ALB"
}

resource "aws_vpc_security_group_egress_rule" "alb_salida_ec2" {
  security_group_id            = aws_security_group.sg_alb.id
  referenced_security_group_id = aws_security_group.sg_ec2.id
  from_port                    = var.api_port
  to_port                      = var.api_port
  ip_protocol                  = "tcp"
  description                  = "Permitir reenvio desde el ALB hacia las EC2 en el puerto de la API"
}

# ==========================================
# 3. REGLAS SG EC2
# ==========================================
resource "aws_vpc_security_group_ingress_rule" "ec2_entrada_alb" {
  security_group_id            = aws_security_group.sg_ec2.id
  referenced_security_group_id = aws_security_group.sg_alb.id
  from_port                    = var.api_port
  to_port                      = var.api_port
  ip_protocol                  = "tcp"
  description                  = "Permitir acceso al puerto de la API unicamente desde el SG del ALB"
}

resource "aws_vpc_security_group_ingress_rule" "ec2_entrada_ssh" {
  count             = var.allowed_ssh_cidr != "" ? 1 : 0
  security_group_id = aws_security_group.sg_ec2.id
  cidr_ipv4         = var.allowed_ssh_cidr
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  description       = "Permitir SSH opcional unicamente desde la IP autorizada"
}

resource "aws_vpc_security_group_egress_rule" "ec2_salida_rds" {
  security_group_id            = aws_security_group.sg_ec2.id
  referenced_security_group_id = aws_security_group.sg_rds.id
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
  description                  = "Permitir salida PostgreSQL desde las EC2 hacia RDS"
}

resource "aws_vpc_security_group_egress_rule" "ec2_salida_https" {
  security_group_id = aws_security_group.sg_ec2.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "Permitir HTTPS saliente para dnf, GitHub y dependencias de Gradle"
}

resource "aws_vpc_security_group_egress_rule" "ec2_salida_http" {
  security_group_id = aws_security_group.sg_ec2.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  description       = "Permitir HTTP saliente para espejos de paquetes dnf"
}

resource "aws_vpc_security_group_egress_rule" "ec2_salida_dns_udp" {
  security_group_id = aws_security_group.sg_ec2.id
  cidr_ipv4         = data.aws_vpc.default.cidr_block
  from_port         = 53
  to_port           = 53
  ip_protocol       = "udp"
  description       = "Permitir resolucion DNS (UDP 53) hacia el resolver de la VPC"
}

resource "aws_vpc_security_group_egress_rule" "ec2_salida_dns_tcp" {
  security_group_id = aws_security_group.sg_ec2.id
  cidr_ipv4         = data.aws_vpc.default.cidr_block
  from_port         = 53
  to_port           = 53
  ip_protocol       = "tcp"
  description       = "Permitir resolucion DNS (TCP 53) hacia el resolver de la VPC"
}

# ==========================================
# 4. REGLAS SG RDS
# ==========================================
resource "aws_vpc_security_group_ingress_rule" "rds_entrada_ec2" {
  security_group_id            = aws_security_group.sg_rds.id
  referenced_security_group_id = aws_security_group.sg_ec2.id
  from_port                    = 5432
  to_port                      = 5432
  ip_protocol                  = "tcp"
  description                  = "Permitir PostgreSQL (5432) unicamente desde el SG de las EC2"
}
