# A self-contained build for trying the module in a sandbox account: its own
# VPC, subnets and security groups, and an on-demand FortiGate with
#
#   - an outside interface (port1) with two private addresses: the primary
#     gets an Elastic IP the module allocates, the secondary gets an existing
#     one, the way a SNAT pool address would be attached
#   - an inside interface (port2) that allows admin access from the VPC
#
# The outside interface is port1 because a new FortiGate fetches its bootstrap
# config over port1, which therefore needs a way to reach S3.
#
# On-demand licensing is billed by the hour through AWS Marketplace, and the
# account must be subscribed to the FortiGate listing first.

provider "aws" {
  region = var.region
}

data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  vpc_cidr     = "10.99.0.0/24"
  outside_cidr = cidrsubnet(local.vpc_cidr, 2, 0)
  inside_cidr  = cidrsubnet(local.vpc_cidr, 2, 1)
  az           = data.aws_availability_zones.available.names[0]
  tags         = { example = "terraform-aws-fortigate-complete" }
}

resource "aws_vpc" "this" {
  cidr_block = local.vpc_cidr
  tags       = merge(local.tags, { Name = "fortigate-example" })
}

resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags   = local.tags
}

resource "aws_subnet" "outside" {
  vpc_id            = aws_vpc.this.id
  availability_zone = local.az
  cidr_block        = local.outside_cidr
  tags              = merge(local.tags, { Name = "fortigate-example-outside" })
}

resource "aws_subnet" "inside" {
  vpc_id            = aws_vpc.this.id
  availability_zone = local.az
  cidr_block        = local.inside_cidr
  tags              = merge(local.tags, { Name = "fortigate-example-inside" })
}

resource "aws_route_table" "outside" {
  vpc_id = aws_vpc.this.id
  tags   = merge(local.tags, { Name = "fortigate-example-outside" })
}

resource "aws_route" "outside_internet" {
  route_table_id         = aws_route_table.outside.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.this.id
}

resource "aws_route_table_association" "outside" {
  subnet_id      = aws_subnet.outside.id
  route_table_id = aws_route_table.outside.id
}

# Outside: nothing in, anything out. A firewall's public interface has to
# reach the internet on whatever its policy allows.
resource "aws_security_group" "outside" {
  name_prefix = "fortigate-example-outside-"
  description = "FortiGate outside interface: no inbound, all outbound"
  vpc_id      = aws_vpc.this.id
  tags        = local.tags
}

#trivy:ignore:AWS-0104
resource "aws_vpc_security_group_egress_rule" "outside_all" {
  security_group_id = aws_security_group.outside.id
  description       = "All outbound"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# Inside: the VPC may reach the firewall, including its admin ports.
resource "aws_security_group" "inside" {
  name_prefix = "fortigate-example-inside-"
  description = "FortiGate inside interface: traffic from the VPC"
  vpc_id      = aws_vpc.this.id
  tags        = local.tags
}

resource "aws_vpc_security_group_ingress_rule" "inside_vpc" {
  security_group_id = aws_security_group.inside.id
  description       = "Anything from the VPC"
  cidr_ipv4         = local.vpc_cidr
  ip_protocol       = "-1"
}

resource "aws_vpc_security_group_egress_rule" "inside_vpc" {
  security_group_id = aws_security_group.inside.id
  description       = "Back into the VPC"
  cidr_ipv4         = local.vpc_cidr
  ip_protocol       = "-1"
}

# Stands in for an address allocated elsewhere and handed to the module.
resource "aws_eip" "pool" {
  domain = "vpc"
  tags   = merge(local.tags, { Name = "fortigate-example-pool" })
}

module "firewall" {
  source = "../.."

  name            = "fortigate-example"
  fortios_version = var.fortios_version
  instance_type   = "c6i.large"
  tags            = local.tags

  config_bucket_name   = var.config_bucket_name
  create_config_bucket = true
  enable_auto_config   = true
  load_default_config  = true

  network_interfaces = {
    inside = {
      device_index       = 1
      subnet_id          = aws_subnet.inside.id
      security_group_ids = [aws_security_group.inside.id]
      allow_access       = ["ping", "https", "ssh"]
    }
    outside = {
      device_index         = 0
      subnet_id            = aws_subnet.outside.id
      security_group_ids   = [aws_security_group.outside.id]
      dhcp_default_gateway = true
      private_ips          = [cidrhost(local.outside_cidr, 10), cidrhost(local.outside_cidr, 11)]

      eips = {
        general = { create = true }
        pool    = { allocation_id = aws_eip.pool.id, private_ip = cidrhost(local.outside_cidr, 11) }
      }
    }
  }

  depends_on = [aws_internet_gateway.this]
}
