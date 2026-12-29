# ==========================================
# CONTRASENA AUTOMATICA SI NO SE DEFINE db_password
# ==========================================
resource "random_password" "db_password" {
  count   = var.db_password == "" ? 1 : 0
  length  = 16
  special = false
}

locals {
  effective_db_password = var.db_password != "" ? var.db_password : random_password.db_password[0].result
}

# ==========================================
# DB SUBNET GROUP (EN >= 2 AZs)
# ==========================================
resource "aws_db_subnet_group" "rds" {
  name       = "${var.project_name}-db-subnet-group-${var.iniciales}"
  subnet_ids = local.eligible_subnet_ids

  tags = {
    Name = "${var.project_name}-db-subnet-group-${var.iniciales}"
  }
}

# ==========================================
# AMAZON RDS POSTGRESQL (SINGLE-AZ, PRIVADO)
# ==========================================
resource "aws_db_instance" "rds" {
  identifier        = "${var.project_name}-rds-${var.iniciales}"
  engine            = "postgres"
  engine_version    = var.db_engine_version
  instance_class    = var.db_instance_class
  allocated_storage = var.db_allocated_storage
  storage_type      = "gp2"
  storage_encrypted = true

  db_name  = var.db_name
  username = var.db_username
  password = local.effective_db_password
  port     = 5432

  multi_az               = false
  publicly_accessible    = false
  db_subnet_group_name   = aws_db_subnet_group.rds.name
  vpc_security_group_ids = [aws_security_group.sg_rds.id]

  backup_retention_period = 0
  skip_final_snapshot     = true
  deletion_protection     = false

  tags = {
    Name = "${var.project_name}-rds-${var.iniciales}"
  }
}
