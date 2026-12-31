data "aws_region" "current" {}
data "aws_partition" "current" {}

data "aws_ec2_instance_type" "this" {
  instance_type = var.instance_type
}

locals {
  is_arm = contains(data.aws_ec2_instance_type.this.supported_architectures, "arm64")

  # AWS Marketplace product codes for FortiGate-VM, as used by Fortinet's own
  # Terraform modules (fortinetdev/terraform-aws-cloud-modules).
  product_codes = {
    byol     = { x86 = "dlaioq277sglm5mw1y1dmeuqa", arm = "33ndn84xbrajb9vmu5lxnfpjq" }
    ondemand = { x86 = "2wqkpek696qhdeo7lbbjncqli", arm = "8gc40z1w65qjt61p9ps88057n" }
  }

  product_code = local.product_codes[var.use_byol ? "byol" : "ondemand"][local.is_arm ? "arm" : "x86"]

  ami = var.override_ami != "" ? var.override_ami : data.aws_ami.fortigate[0].id

  primary_interface = one([for name, nic in var.network_interfaces : name if nic.device_index == 0])

  # One entry per Elastic IP, keyed "<interface>/<eip>".
  eips = merge([
    for nic_name, nic in var.network_interfaces : {
      for eip_name, eip in nic.eips : "${nic_name}/${eip_name}" => merge(eip, { interface = nic_name })
    }
  ]...)

  userdata = jsonencode({
    bucket  = var.config_bucket_name
    region  = var.config_bucket_region == "" ? data.aws_region.current.region : var.config_bucket_region
    license = var.use_byol ? var.config_bucket_license_file : ""
    config  = "/${var.config_bucket_config_file}"
  })
}

data "aws_ami" "fortigate" {
  count = var.override_ami == "" ? 1 : 0

  most_recent = true
  owners      = ["aws-marketplace"]

  filter {
    name   = "name"
    values = ["FortiGate-VM*(${var.fortios_version}*"]
  }

  filter {
    name   = "product-code"
    values = [local.product_code]
  }
}

module "fortigate_password" {
  count = var.load_default_config ? 1 : 0

  source  = "rhythmictech/secretsmanager-random-secret/aws"
  version = "~> 1.4"

  name_prefix      = var.name
  description      = "${var.name} admin password"
  length           = 20
  override_special = "@#$%^*()-=_+[]{};<>?,./"
  tags             = var.tags
}

module "keypair" {
  count = var.create_keypair ? 1 : 0

  source  = "rhythmictech/secretsmanager-keypair/aws"
  version = "~> 0.0.4"

  name_prefix = var.name
  description = "${var.name} SSH keypair"
  tags        = var.tags
}

resource "aws_network_interface" "this" {
  for_each = var.network_interfaces

  description       = each.value.description
  subnet_id         = each.value.subnet_id
  security_groups   = each.value.security_group_ids
  source_dest_check = each.value.source_dest_check

  # An ordered list, so the first address is the primary one. With no list,
  # AWS assigns a single primary address.
  private_ip_list_enabled = length(each.value.private_ips) > 0
  private_ip_list         = length(each.value.private_ips) > 0 ? each.value.private_ips : null

  tags = merge(var.tags, { "Name" = "${var.name}-${each.key}" })
}

resource "aws_instance" "this" {
  ami                  = local.ami
  ebs_optimized        = true
  iam_instance_profile = aws_iam_instance_profile.this.name
  instance_type        = var.instance_type
  key_name             = try(module.keypair[0].key_name, var.keypair)
  user_data            = var.enable_auto_config ? local.userdata : null

  primary_network_interface {
    network_interface_id = aws_network_interface.this[local.primary_interface].id
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = var.metadata_http_tokens
    http_put_response_hop_limit = 1
  }

  root_block_device {
    encrypted  = var.root_volume_encrypted
    kms_key_id = var.root_volume_kms_key_id
  }

  tags = merge(var.tags, { "Name" = var.name })

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [ami, user_data]

    precondition {
      condition     = var.override_ami != "" || var.fortios_version != ""
      error_message = "Set fortios_version (for example \"7.6\") or override_ami."
    }
  }

  depends_on = [aws_s3_object.default_config]
}

resource "aws_network_interface_attachment" "this" {
  for_each = { for name, nic in var.network_interfaces : name => nic if nic.device_index > 0 }

  instance_id          = aws_instance.this.id
  network_interface_id = aws_network_interface.this[each.key].id
  device_index         = each.value.device_index
}

resource "aws_eip" "this" {
  for_each = { for key, eip in local.eips : key => eip if eip.create }

  domain = "vpc"
  tags   = merge(var.tags, { "Name" = "${var.name}-${replace(each.key, "/", "-")}" })
}

resource "aws_eip_association" "this" {
  for_each = local.eips

  allocation_id        = each.value.create ? aws_eip.this[each.key].id : each.value.allocation_id
  network_interface_id = aws_network_interface.this[each.value.interface].id
  private_ip_address   = each.value.private_ip
}

resource "aws_route53_record" "this" {
  count = var.create_route53_address ? 1 : 0

  name    = var.route53_address
  records = [aws_eip_association.this[var.route53_eip].public_ip]
  ttl     = "60"
  type    = "A"
  zone_id = var.route53_zone_id
}
