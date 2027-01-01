variable "create_keypair" {
  default     = true
  description = "Whether to create a keypair for this instance, which will be stored in Secrets Manager"
  type        = bool
}

variable "enable_sdn_access" {
  default     = false
  description = "Enable FortiGate SDN access to AWS resources"
  type        = bool
}

variable "fortios_version" {
  default     = ""
  description = "FortiOS version to launch, as a prefix of the Marketplace image version (`7.6` takes the newest 7.6.x, `7.6.4` takes exactly that). Required unless `override_ami` is set. The image is only chosen at creation; later image releases never replace the instance."
  type        = string
}

variable "instance_type" {
  default     = "m5.large"
  description = "Instance type for FG. Graviton types select the ARM image."
  type        = string
}

variable "keypair" {
  default     = null
  description = "Keypair to use for EC2 instance (set to blank to omit a keypair, not used if `create_keypair==true`)"
  type        = string
}

variable "metadata_http_tokens" {
  default     = "required"
  description = "`required` enforces IMDSv2 on the instance. Set to `optional` only for a FortiOS release that cannot bootstrap or use its AWS connector over IMDSv2."
  type        = string

  validation {
    condition     = contains(["required", "optional"], var.metadata_http_tokens)
    error_message = "The metadata_http_tokens value must be \"required\" or \"optional\"."
  }
}

variable "name" {
  default     = "fortigate"
  description = "Name of this Fortigate instance"
  type        = string
}

variable "network_interfaces" {
  description = <<-EOT
    Network interfaces to create and attach, keyed by a name of your choice. The interface with `device_index = 0` is the primary one and becomes `port1`; `device_index = 1` becomes `port2`, and so on.

    - `device_index`: position on the instance. Exactly one interface must be 0, and each must be unique. A new FortiGate fetches its bootstrap config over `port1`, so with `enable_auto_config` the interface at index 0 needs a path to S3 (an Elastic IP, a NAT route or an S3 endpoint).
    - `subnet_id`: subnet for the interface.
    - `security_group_ids`: security groups for the interface. The module creates none.
    - `description`: description of the interface.
    - `private_ips`: private addresses in order; the first is the primary. Leave empty for one address assigned by AWS. List secondary addresses here to use them for SNAT pools or VIPs.
    - `source_dest_check`: leave `false` for interfaces that forward traffic.
    - `eips`: Elastic IPs to associate, keyed by a name of your choice. Each either names an existing `allocation_id` or sets `create = true` to have the module allocate one. `private_ip` chooses which private address it maps to; leave null for the primary.
    - `allow_access`: administrative access to allow on the interface in the default config (`load_default_config`). Any of `ping`, `https`, `ssh`, `fgfm`, `snmp`. Empty allows none.
    - `dhcp_default_gateway`: whether the interface takes its default route from DHCP in the default config. Set on the interface that faces the internet.
  EOT

  type = map(object({
    device_index       = number
    subnet_id          = string
    security_group_ids = list(string)
    description        = optional(string)
    private_ips        = optional(list(string), [])
    source_dest_check  = optional(bool, false)
    eips = optional(map(object({
      allocation_id = optional(string)
      create        = optional(bool, false)
      private_ip    = optional(string)
    })), {})
    allow_access         = optional(list(string), [])
    dhcp_default_gateway = optional(bool, false)
  }))

  validation {
    condition     = length([for nic in values(var.network_interfaces) : nic if nic.device_index == 0]) == 1
    error_message = "Exactly one interface must have device_index = 0."
  }

  validation {
    condition     = length(distinct([for nic in values(var.network_interfaces) : nic.device_index])) == length(var.network_interfaces)
    error_message = "Each interface needs a unique device_index."
  }

  validation {
    condition = alltrue(flatten([
      for nic in values(var.network_interfaces) : [
        for eip in values(nic.eips) : eip.create != (eip.allocation_id != null)
      ]
    ]))
    error_message = "Each Elastic IP must either set allocation_id or set create = true, not both."
  }

  validation {
    condition = alltrue(flatten([
      for nic in values(var.network_interfaces) : [
        for access in nic.allow_access : contains(["ping", "https", "ssh", "fgfm", "snmp"], access)
      ]
    ]))
    error_message = "The allow_access values must be from: ping, https, ssh, fgfm, snmp."
  }
}

variable "override_ami" {
  default     = ""
  description = "Specify to force a specific AMI"
  type        = string
}

variable "root_volume_encrypted" {
  default     = true
  description = "Encrypt the root volume. The image's log disk follows the account's EBS encryption default; this module does not change it."
  type        = bool
}

variable "root_volume_kms_key_id" {
  default     = null
  description = "KMS key ARN for the root volume. Null uses the account's default EBS key."
  type        = string
}

variable "tags" {
  default     = {}
  description = "Tags to apply to supported resources (don't include name tag)"
  type        = map(string)
}

variable "use_byol" {
  default     = false
  description = "Use BYOL license (as opposed to on demand pricing)"
  type        = bool
}

########################################
# Auto Config Settings
########################################
variable "create_config_bucket" {
  default     = false
  description = "Create a bucket for configuration auto loading"
  type        = bool
}

variable "config_bucket_kms_key_arn" {
  default     = null
  description = "KMS key ARN for the config bucket created by this module. Null uses the AWS managed S3 key."
  type        = string
}

variable "config_bucket_name" {
  default     = ""
  description = "Name of config bucket. If `create_config_bucket = true`, a bucket with this name will be created."
  type        = string
}

variable "config_bucket_config_file" {
  default     = "fortigate.conf"
  description = "Name of the configuration file in the S3 bucket"
  type        = string
}

variable "config_bucket_license_file" {
  default     = ""
  description = "Name of the license file (leave blank if using on demand)"
  type        = string
}

variable "config_bucket_region" {
  default     = ""
  description = "Region that the S3 bucket is in. Required when the bucket is not created by this module."
  type        = string
}

variable "create_config_bucket_iam_policy" {
  default     = true
  description = "Attach an IAM policy granting the FortiGate instance read access to all objects in the bucket."
  type        = bool
}

variable "enable_auto_config" {
  default     = false
  description = "Enable auto configuration"
  type        = bool
}

variable "load_default_config" {
  default     = false
  description = "Place a default configuration file in the config bucket with the specified name. It sets the admin password and, per interface, DHCP addressing and the `allow_access` list."
  type        = bool
}

########################################
# Route 53 Settings
########################################
variable "create_route53_address" {
  default     = false
  description = "Create a Route53 record for one of the Elastic IPs (`route53_eip`)"
  type        = bool
}

variable "route53_address" {
  default     = ""
  description = "Route 53 address (do not include full domain)"
  type        = string
}

variable "route53_eip" {
  default     = ""
  description = "Which Elastic IP the Route53 record points at, as `<interface>/<eip>` using the keys from `network_interfaces`"
  type        = string
}

variable "route53_zone_id" {
  default     = ""
  description = "Route 53 zone for the record"
  type        = string
}
