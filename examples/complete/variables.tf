variable "config_bucket_name" {
  description = "Globally unique name for the bootstrap config bucket this example creates"
  type        = string
}

variable "fortios_version" {
  default     = "7.6"
  description = "FortiOS version to launch"
  type        = string
}

variable "region" {
  default     = "us-east-1"
  description = "Region to build in"
  type        = string
}
