# ==========================================
# AMI DINAMICA DE AMAZON LINUX 2023 (x86_64)
# ==========================================
data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# ==========================================
# 3 INSTANCIAS EC2 DISTRIBUIDAS EN >= 2 AZs
# ==========================================
resource "aws_instance" "api" {
  count                       = var.instance_count
  ami                         = data.aws_ami.al2023.id
  instance_type               = var.instance_type
  subnet_id                   = local.eligible_subnet_ids[count.index % length(local.eligible_subnet_ids)]
  key_name                    = var.key_name != "" ? var.key_name : null
  vpc_security_group_ids      = [aws_security_group.sg_ec2.id]
  associate_public_ip_address = true
  user_data_replace_on_change = true

  depends_on = [aws_db_instance.rds]

  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    api_repo_url    = var.api_repo_url
    api_repo_branch = var.api_repo_branch
    api_port        = var.api_port
    db_host         = aws_db_instance.rds.address
    db_port         = aws_db_instance.rds.port
    db_name         = var.db_name
    db_user         = var.db_username
    db_password     = local.effective_db_password
  })

  tags = {
    Name = "${var.project_name}-ec2-${var.iniciales}-${count.index + 1}"
  }
}
