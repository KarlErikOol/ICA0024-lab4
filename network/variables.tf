variable "vpc_cidr" {
  description = "Address range of the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnets" {
  description = "Public subnets: availability zone => address range inside the VPC."
  type        = map(string)
  default = {
    "eu-north-1a" = "10.0.1.0/24"
  }
}
