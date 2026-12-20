# The app reads these through terraform_remote_state, so renaming one breaks it.

output "vpc_id" {
  description = "ID of the VPC."
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets, ordered by availability zone."
  value       = [for az in sort(keys(aws_subnet.public)) : aws_subnet.public[az].id]
  # Instances started in these subnets need the route to the internet to exist.
  depends_on = [aws_route_table_association.public]
}
