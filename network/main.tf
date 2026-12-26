provider "aws" {
  region = "eu-north-1"

  default_tags {
    tags = {
      Project   = "group3-lab4"
      Owner     = "group3"
      Part      = "network"
      ManagedBy = "terraform"
    }
  }
}

resource "aws_vpc" "main" {
  #checkov:skip=CKV2_AWS_11:flow logs need permissions the student account doesn't give, and nothing would read them
  #checkov:skip=CKV2_AWS_12:no server uses the default security group, each one gets its own (modules/web-server)
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "group3-lab4-vpc" }
}

resource "aws_subnet" "public" {
  #checkov:skip=CKV_AWS_130:public on purpose, the web servers must be reachable from the internet
  for_each = var.public_subnets

  vpc_id                  = aws_vpc.main.id
  availability_zone       = each.key
  cidr_block              = each.value
  map_public_ip_on_launch = true

  tags = { Name = "group3-lab4-public-${each.key}" }
}

# Public means: a route to the internet gateway.
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = { Name = "group3-lab4-igw" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = { Name = "group3-lab4-public" }
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}
