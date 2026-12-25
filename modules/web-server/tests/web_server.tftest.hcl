# Uses a fake AWS provider: no login needed and nothing is created.
mock_provider "aws" {}

variables {
  name      = "group3-lab4-test"
  vpc_id    = "vpc-12345678"
  subnet_id = "subnet-12345678"
}

run "http_is_open" {
  command = plan

  assert {
    condition = (
      aws_vpc_security_group_ingress_rule.http.from_port == 80 &&
      aws_vpc_security_group_ingress_rule.http.to_port == 80 &&
      aws_vpc_security_group_ingress_rule.http.ip_protocol == "tcp"
    )
    error_message = "The security group must open TCP port 80."
  }

  assert {
    condition     = aws_vpc_security_group_ingress_rule.http.cidr_ipv4 == "0.0.0.0/0"
    error_message = "Port 80 must be open to everyone."
  }
}

run "server_settings" {
  command = plan

  assert {
    condition     = aws_instance.web.instance_type == "t3.micro"
    error_message = "The default instance type must be t3.micro."
  }

  assert {
    condition     = aws_instance.web.subnet_id == var.subnet_id
    error_message = "The server must be in the given subnet."
  }

  assert {
    condition     = strcontains(aws_instance.web.user_data, "Hello from group3-lab4-test")
    error_message = "The web page must show the server name."
  }
}

run "instance_type_can_be_changed" {
  command = plan

  variables {
    instance_type = "t3.small"
  }

  assert {
    condition     = aws_instance.web.instance_type == "t3.small"
    error_message = "The instance_type input must be used."
  }
}

# IDs are known only after apply. With the fake provider this is safe.
run "parts_are_connected" {
  command = apply

  assert {
    condition     = contains(aws_instance.web.vpc_security_group_ids, aws_security_group.web.id)
    error_message = "The server must use the web security group."
  }

  assert {
    condition     = output.instance_id == aws_instance.web.id
    error_message = "instance_id must be the ID of the server."
  }

  assert {
    condition     = output.public_ip == aws_instance.web.public_ip
    error_message = "public_ip must be the address of the server."
  }
}
