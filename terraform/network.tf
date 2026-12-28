# ==========================================
# VPC Y SUBREDES POR DEFECTO
# ==========================================
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_subnet" "default_details" {
  for_each = toset(data.aws_subnets.default.ids)
  id       = each.value
}

locals {
  # Agrupacion por AZ excluyendo us-east-1e (limitacion conocida de t3.small en us-east-1)
  az_to_subnets = {
    for id, s in data.aws_subnet.default_details :
    s.availability_zone => id...
    if s.availability_zone != "us-east-1e"
  }

  sorted_azs = sort(keys(local.az_to_subnets))

  # Una subred por cada AZ distinta para garantizar distribucion real en >= 2 AZs
  eligible_subnet_ids = [
    for az in local.sorted_azs : sort(local.az_to_subnets[az])[0]
  ]
}
