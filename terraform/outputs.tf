output "alb_dns_name" {
  description = "DNS publico del Application Load Balancer"
  value       = aws_lb.alb.dns_name
}

output "api_base_url" {
  description = "URL base publica de la API RESTful detras del ALB"
  value       = "http://${aws_lb.alb.dns_name}"
}

output "ec2_instance_ids" {
  description = "IDs de las 3 instancias EC2"
  value       = aws_instance.api[*].id
}

output "ec2_private_ips" {
  description = "IPs privadas de las 3 instancias EC2"
  value       = aws_instance.api[*].private_ip
}

output "ec2_availability_zones" {
  description = "Zonas de disponibilidad donde se desplegaron las instancias EC2"
  value       = aws_instance.api[*].availability_zone
}

output "ec2_instances_summary" {
  description = "Resumen de las instancias EC2 desplegadas (nombre, ID, IP privada y AZ)"
  value = [
    for idx, inst in aws_instance.api : {
      name              = inst.tags["Name"]
      id                = inst.id
      private_ip        = inst.private_ip
      availability_zone = inst.availability_zone
    }
  ]
}

output "rds_endpoint" {
  description = "Endpoint privado (host:puerto) de la instancia Amazon RDS PostgreSQL"
  value       = aws_db_instance.rds.endpoint
}
