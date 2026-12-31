module "firewall" {
  source = "../.."

  fortios_version      = "7.6"
  instance_type        = "c6i.large"
  config_bucket_name   = "fortigate-config"
  create_config_bucket = true
  enable_auto_config   = true
  load_default_config  = true

  network_interfaces = {
    inside = {
      device_index       = 0
      subnet_id          = "subnet-01234567891"
      security_group_ids = ["sg-01234567891"]
      allow_access       = ["ping", "https", "ssh"]
    }
    outside = {
      device_index         = 1
      subnet_id            = "subnet-01234567890"
      security_group_ids   = ["sg-01234567890"]
      dhcp_default_gateway = true
      eips                 = { egress = { create = true } }
    }
  }
}
