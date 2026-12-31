# One outside interface carrying three public addresses: a general one the
# module allocates on the primary private address, and two existing Elastic IPs
# on secondary private addresses for use as SNAT pools on the firewall.
module "firewall" {
  source = "../.."

  fortios_version = "7.6"
  instance_type   = "c6i.large"

  network_interfaces = {
    inside = {
      device_index       = 0
      subnet_id          = "subnet-01234567891"
      security_group_ids = ["sg-01234567891"]
    }
    outside = {
      device_index       = 1
      subnet_id          = "subnet-01234567890"
      security_group_ids = ["sg-01234567890"]
      private_ips        = ["10.0.0.10", "10.0.0.11", "10.0.0.12"]

      eips = {
        general = { create = true }
        pool-a  = { allocation_id = "eipalloc-01234567890abcdef", private_ip = "10.0.0.11" }
        pool-b  = { allocation_id = "eipalloc-01234567890abcde0", private_ip = "10.0.0.12" }
      }
    }
  }
}
