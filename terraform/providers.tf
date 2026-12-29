terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

# AWS Academy Learner Lab: utiliza el perfil por defecto en ~/.aws/credentials
# (con aws_session_token efimero) sin hardcodear credenciales ni perfiles.
provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.project_name
      Owner     = var.iniciales
      ManagedBy = "Terraform"
    }
  }
}
