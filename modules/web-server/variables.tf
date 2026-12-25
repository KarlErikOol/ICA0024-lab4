variable "name" {
  description = "Name of the server, used in AWS names and on the web page. Start it with group3-lab4-."
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC for the security group."
  type        = string
}

variable "subnet_id" {
  description = "ID of a public subnet in that VPC."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type."
  type        = string
  default     = "t3.micro"
}
