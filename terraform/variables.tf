variable "region" {
  description = "Region de AWS donde se desplegaran los recursos"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nombre base del proyecto para nombrar recursos y etiquetas"
  type        = string
  default     = "api-productos"
}

variable "iniciales" {
  description = "Iniciales del estudiante para nomenclatura de recursos"
  type        = string
  default     = "dt"
}

variable "instance_type" {
  description = "Tipo de instancia EC2 para la API Quarkus"
  type        = string
  default     = "t3.small"
}

variable "instance_count" {
  description = "Cantidad de instancias EC2 detras del ALB (minimo 3)"
  type        = number
  default     = 3

  validation {
    condition     = var.instance_count >= 3
    error_message = "Debe desplegar al menos 3 instancias EC2."
  }
}

variable "api_port" {
  description = "Puerto HTTP interno donde escucha la API Quarkus en las EC2"
  type        = number
  default     = 8080
}

variable "api_repo_url" {
  description = "URL publica HTTPS del monorepo en GitHub para clonar api/ desde user_data"
  type        = string
  default     = "https://github.com/Dennis290699/api-restful-aws.git"
}

variable "api_repo_branch" {
  description = "Rama del repositorio GitHub a clonar en las instancias EC2"
  type        = string
  default     = "main"
}

variable "key_name" {
  description = "Nombre opcional del Key Pair SSH en AWS (dejar vacio si no se requiere SSH)"
  type        = string
  default     = ""
}

variable "allowed_ssh_cidr" {
  description = "CIDR autorizado para SSH (ej. x.x.x.x/32). Vacio deshabilita SSH; prohibido 0.0.0.0/0"
  type        = string
  default     = ""

  validation {
    condition     = var.allowed_ssh_cidr == "" || var.allowed_ssh_cidr != "0.0.0.0/0"
    error_message = "No se permite abrir SSH (puerto 22) a 0.0.0.0/0. Use una IP especifica (/32) o dejelo vacio."
  }
}

variable "db_name" {
  description = "Nombre de la base de datos PostgreSQL en Amazon RDS"
  type        = string
  default     = "productosdb"
}

variable "db_username" {
  description = "Usuario administrador de PostgreSQL en Amazon RDS"
  type        = string
  default     = "postgres"
}

variable "db_password" {
  description = "Contrasena de PostgreSQL en Amazon RDS (vacio = genera una contrasena aleatoria segura de 16 caracteres)"
  type        = string
  default     = ""
  sensitive   = true

  validation {
    condition     = var.db_password == "" || length(var.db_password) >= 8
    error_message = "Si especifica db_password, debe tener al menos 8 caracteres (o dejelo vacio para generacion automatica)."
  }
}

variable "db_instance_class" {
  description = "Clase de instancia de Amazon RDS PostgreSQL"
  type        = string
  default     = "db.t3.micro"
}

variable "db_allocated_storage" {
  description = "Almacenamiento asignado en GB para Amazon RDS"
  type        = number
  default     = 20
}

variable "db_engine_version" {
  description = "Version de PostgreSQL para Amazon RDS"
  type        = string
  default     = "16"
}
