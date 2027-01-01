# terraform-aws-fortigate

[![tflint](https://github.com/rhythmictech/terraform-aws-fortigate/workflows/tflint/badge.svg?branch=master&event=push)](https://github.com/rhythmictech/terraform-aws-fortigate/actions?query=workflow%3Atflint+event%3Apush+branch%3Amaster)
[![trivy](https://github.com/rhythmictech/terraform-aws-fortigate/workflows/trivy/badge.svg?branch=master&event=push)](https://github.com/rhythmictech/terraform-aws-fortigate/actions?query=workflow%3Atrivy+event%3Apush+branch%3Amaster)
[![yamllint](https://github.com/rhythmictech/terraform-aws-fortigate/workflows/yamllint/badge.svg?branch=master&event=push)](https://github.com/rhythmictech/terraform-aws-fortigate/actions?query=workflow%3Ayamllint+event%3Apush+branch%3Amaster)
[![misspell](https://github.com/rhythmictech/terraform-aws-fortigate/workflows/misspell/badge.svg?branch=master&event=push)](https://github.com/rhythmictech/terraform-aws-fortigate/actions?query=workflow%3Amisspell+event%3Apush+branch%3Amaster)
[![pre-commit-check](https://github.com/rhythmictech/terraform-aws-fortigate/workflows/pre-commit-check/badge.svg?branch=master&event=push)](https://github.com/rhythmictech/terraform-aws-fortigate/actions?query=workflow%3Apre-commit-check+event%3Apush+branch%3Amaster)
<a href="https://twitter.com/intent/follow?screen_name=RhythmicTech"><img src="https://img.shields.io/twitter/follow/RhythmicTech?style=social&logo=twitter" alt="follow on Twitter"></a>

Create a single FortiGate-VM with any number of network interfaces. Each interface takes its own subnet, security groups, ordered private addresses and Elastic IPs, either existing ones or ones the module allocates. The module can optionally bootstrap the FortiGate from an S3 bucket, using a configuration file you supply or a basic default one.

The instance is protected against replacement: `prevent_destroy` is set, and changes to the image or user data are ignored after creation. A new FortiOS image release never replaces a running firewall.

## Usage

```hcl
module "firewall" {
  source  = "rhythmictech/fortigate/aws"
  version = "~> 0.3"

  fortios_version = "7.6"
  instance_type   = "c6i.large"

  network_interfaces = {
    inside = {
      device_index       = 1
      subnet_id          = "subnet-01234567891"
      security_group_ids = ["sg-01234567891"]
    }
    outside = {
      device_index       = 0
      subnet_id          = "subnet-01234567890"
      security_group_ids = ["sg-01234567890"]
      eips               = { egress = { create = true } }
    }
  }
}
```

See `examples/snat-pools` for existing Elastic IPs on secondary private addresses, and `examples/complete` for a self-contained build to try in a sandbox account.

A new FortiGate fetches its bootstrap config over `port1`. With `enable_auto_config`, give the interface at `device_index = 0` a path to S3: an Elastic IP, a NAT route or an S3 endpoint.

## Security groups

The module creates no security groups. Supply them per interface. Keep administrative ports off any interface that faces the internet.

## Default config

With `load_default_config`, the module writes a starting config to the bucket: the admin password, DHCP addressing on every interface, and the administrative access you list per interface in `allow_access`. An interface with an empty list gets none.

*Warning*: the admin password is generated in Secrets Manager but is then written into the config file in S3. It is in S3 and in the Terraform state in plain text. Change the password after provisioning and turn `load_default_config` off, which removes the temporary secret from S3 and Secrets Manager.

## Instance settings

- **IMDSv2** is required by default (`metadata_http_tokens`). Launching a FortiGate with it required has not been tested with this module; if a FortiOS release cannot bootstrap that way, set it to `optional`.
- **The root volume is encrypted** by default. The log disk defined by the image follows the account-level EBS encryption default, which this module does not change.
- **The image** is found by Marketplace product code and `fortios_version`, for x86 or Graviton according to the instance type. Use `override_ami` to pin one.

## Upgrading from 0.1 or 0.2

0.3 is a breaking release, intended for new deployments. An instance built with an earlier release cannot be moved to 0.3 in place: the interfaces are now separate resources and the primary interface is attached explicitly, which Terraform sees as a replacement (and `prevent_destroy` refuses). Keep existing deployments pinned below 0.3 (`version = "< 0.3"`).

- `internal_subnet_id` and `external_subnet_id` are replaced by `network_interfaces`.
- The module no longer creates security groups. `vpc_id`, `allowed_admin_cidrs`, `allowed_admin_security_group_id` and `https_admin_port` are removed.
- The module no longer always allocates an Elastic IP. Ask for one with `eips = { name = { create = true } }`, or pass an existing `allocation_id`.
- `ami_account_id`, `ami_byol_filter` and `ami_ondemand_filter` are replaced by `fortios_version`.
- Outputs `eip_fortigate`, `security_group_external` and `security_group_internal` are removed. `eips`, `network_interface_ids`, `private_ips`, `iam_role_arn` and `iam_role_name` are added.
- The Route53 record needs `route53_eip` to say which Elastic IP it points at.
- Requires Terraform 1.5 or later and AWS provider 6.10 or later.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 6.10 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 6.10 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_fortigate_password"></a> [fortigate\_password](#module\_fortigate\_password) | rhythmictech/secretsmanager-random-secret/aws | ~> 1.4 |
| <a name="module_keypair"></a> [keypair](#module\_keypair) | rhythmictech/secretsmanager-keypair/aws | ~> 0.0.4 |

## Resources

| Name | Type |
| ---- | ---- |
| [aws_eip.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip) | resource |
| [aws_eip_association.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/eip_association) | resource |
| [aws_iam_instance_profile.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_instance_profile) | resource |
| [aws_iam_policy.bucket_access](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_policy) | resource |
| [aws_iam_role.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy_attachment.bucket_access](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_iam_role_policy_attachment.sdn_access](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy_attachment) | resource |
| [aws_instance.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/instance) | resource |
| [aws_network_interface.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/network_interface) | resource |
| [aws_network_interface_attachment.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/network_interface_attachment) | resource |
| [aws_route53_record.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/route53_record) | resource |
| [aws_s3_bucket.config](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket) | resource |
| [aws_s3_bucket_public_access_block.config](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_public_access_block) | resource |
| [aws_s3_bucket_server_side_encryption_configuration.config](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_server_side_encryption_configuration) | resource |
| [aws_s3_bucket_versioning.config](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_versioning) | resource |
| [aws_s3_object.default_config](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_object) | resource |
| [aws_ami.fortigate](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ami) | data source |
| [aws_ec2_instance_type.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/ec2_instance_type) | data source |
| [aws_iam_policy_document.assume](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_iam_policy_document.bucket_access](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/iam_policy_document) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |
| [aws_region.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/region) | data source |
| [aws_secretsmanager_secret_version.password](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/secretsmanager_secret_version) | data source |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_config_bucket_config_file"></a> [config\_bucket\_config\_file](#input\_config\_bucket\_config\_file) | Name of the configuration file in the S3 bucket | `string` | `"fortigate.conf"` | no |
| <a name="input_config_bucket_kms_key_arn"></a> [config\_bucket\_kms\_key\_arn](#input\_config\_bucket\_kms\_key\_arn) | KMS key ARN for the config bucket created by this module. Null uses the AWS managed S3 key. | `string` | `null` | no |
| <a name="input_config_bucket_license_file"></a> [config\_bucket\_license\_file](#input\_config\_bucket\_license\_file) | Name of the license file (leave blank if using on demand) | `string` | `""` | no |
| <a name="input_config_bucket_name"></a> [config\_bucket\_name](#input\_config\_bucket\_name) | Name of config bucket. If `create_config_bucket = true`, a bucket with this name will be created. | `string` | `""` | no |
| <a name="input_config_bucket_region"></a> [config\_bucket\_region](#input\_config\_bucket\_region) | Region that the S3 bucket is in. Required when the bucket is not created by this module. | `string` | `""` | no |
| <a name="input_create_config_bucket"></a> [create\_config\_bucket](#input\_create\_config\_bucket) | Create a bucket for configuration auto loading | `bool` | `false` | no |
| <a name="input_create_config_bucket_iam_policy"></a> [create\_config\_bucket\_iam\_policy](#input\_create\_config\_bucket\_iam\_policy) | Attach an IAM policy granting the FortiGate instance read access to all objects in the bucket. | `bool` | `true` | no |
| <a name="input_create_keypair"></a> [create\_keypair](#input\_create\_keypair) | Whether to create a keypair for this instance, which will be stored in Secrets Manager | `bool` | `true` | no |
| <a name="input_create_route53_address"></a> [create\_route53\_address](#input\_create\_route53\_address) | Create a Route53 record for one of the Elastic IPs (`route53_eip`) | `bool` | `false` | no |
| <a name="input_enable_auto_config"></a> [enable\_auto\_config](#input\_enable\_auto\_config) | Enable auto configuration | `bool` | `false` | no |
| <a name="input_enable_sdn_access"></a> [enable\_sdn\_access](#input\_enable\_sdn\_access) | Enable FortiGate SDN access to AWS resources | `bool` | `false` | no |
| <a name="input_fortios_version"></a> [fortios\_version](#input\_fortios\_version) | FortiOS version to launch, as a prefix of the Marketplace image version (`7.6` takes the newest 7.6.x, `7.6.4` takes exactly that). Required unless `override_ami` is set. The image is only chosen at creation; later image releases never replace the instance. | `string` | `""` | no |
| <a name="input_instance_type"></a> [instance\_type](#input\_instance\_type) | Instance type for FG. Graviton types select the ARM image. | `string` | `"m5.large"` | no |
| <a name="input_keypair"></a> [keypair](#input\_keypair) | Keypair to use for EC2 instance (set to blank to omit a keypair, not used if `create_keypair==true`) | `string` | `null` | no |
| <a name="input_load_default_config"></a> [load\_default\_config](#input\_load\_default\_config) | Place a default configuration file in the config bucket with the specified name. It sets the admin password and, per interface, DHCP addressing and the `allow_access` list. | `bool` | `false` | no |
| <a name="input_metadata_http_tokens"></a> [metadata\_http\_tokens](#input\_metadata\_http\_tokens) | `required` enforces IMDSv2 on the instance. Set to `optional` only for a FortiOS release that cannot bootstrap or use its AWS connector over IMDSv2. | `string` | `"required"` | no |
| <a name="input_name"></a> [name](#input\_name) | Name of this Fortigate instance | `string` | `"fortigate"` | no |
| <a name="input_network_interfaces"></a> [network\_interfaces](#input\_network\_interfaces) | Network interfaces to create and attach, keyed by a name of your choice. The interface with `device_index = 0` is the primary one and becomes `port1`; `device_index = 1` becomes `port2`, and so on.<br/><br/>- `device_index`: position on the instance. Exactly one interface must be 0, and each must be unique. A new FortiGate fetches its bootstrap config over `port1`, so with `enable_auto_config` the interface at index 0 needs a path to S3 (an Elastic IP, a NAT route or an S3 endpoint).<br/>- `subnet_id`: subnet for the interface.<br/>- `security_group_ids`: security groups for the interface. The module creates none.<br/>- `description`: description of the interface.<br/>- `private_ips`: private addresses in order; the first is the primary. Leave empty for one address assigned by AWS. List secondary addresses here to use them for SNAT pools or VIPs.<br/>- `source_dest_check`: leave `false` for interfaces that forward traffic.<br/>- `eips`: Elastic IPs to associate, keyed by a name of your choice. Each either names an existing `allocation_id` or sets `create = true` to have the module allocate one. `private_ip` chooses which private address it maps to; leave null for the primary.<br/>- `allow_access`: administrative access to allow on the interface in the default config (`load_default_config`). Any of `ping`, `https`, `ssh`, `fgfm`, `snmp`. Empty allows none.<br/>- `dhcp_default_gateway`: whether the interface takes its default route from DHCP in the default config. Set on the interface that faces the internet. | <pre>map(object({<br/>    device_index       = number<br/>    subnet_id          = string<br/>    security_group_ids = list(string)<br/>    description        = optional(string)<br/>    private_ips        = optional(list(string), [])<br/>    source_dest_check  = optional(bool, false)<br/>    eips = optional(map(object({<br/>      allocation_id = optional(string)<br/>      create        = optional(bool, false)<br/>      private_ip    = optional(string)<br/>    })), {})<br/>    allow_access         = optional(list(string), [])<br/>    dhcp_default_gateway = optional(bool, false)<br/>  }))</pre> | n/a | yes |
| <a name="input_override_ami"></a> [override\_ami](#input\_override\_ami) | Specify to force a specific AMI | `string` | `""` | no |
| <a name="input_root_volume_encrypted"></a> [root\_volume\_encrypted](#input\_root\_volume\_encrypted) | Encrypt the root volume. The image's log disk follows the account's EBS encryption default; this module does not change it. | `bool` | `true` | no |
| <a name="input_root_volume_kms_key_id"></a> [root\_volume\_kms\_key\_id](#input\_root\_volume\_kms\_key\_id) | KMS key ARN for the root volume. Null uses the account's default EBS key. | `string` | `null` | no |
| <a name="input_route53_address"></a> [route53\_address](#input\_route53\_address) | Route 53 address (do not include full domain) | `string` | `""` | no |
| <a name="input_route53_eip"></a> [route53\_eip](#input\_route53\_eip) | Which Elastic IP the Route53 record points at, as `<interface>/<eip>` using the keys from `network_interfaces` | `string` | `""` | no |
| <a name="input_route53_zone_id"></a> [route53\_zone\_id](#input\_route53\_zone\_id) | Route 53 zone for the record | `string` | `""` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to supported resources (don't include name tag) | `map(string)` | `{}` | no |
| <a name="input_use_byol"></a> [use\_byol](#input\_use\_byol) | Use BYOL license (as opposed to on demand pricing) | `bool` | `false` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_eips"></a> [eips](#output\_eips) | Elastic IPs associated with the firewall, keyed `<interface>/<eip>` |
| <a name="output_iam_role_arn"></a> [iam\_role\_arn](#output\_iam\_role\_arn) | ARN of the instance role |
| <a name="output_iam_role_name"></a> [iam\_role\_name](#output\_iam\_role\_name) | Name of the instance role, for attaching further policies |
| <a name="output_instance_fortigate"></a> [instance\_fortigate](#output\_instance\_fortigate) | Fortigate Instance ID |
| <a name="output_instance_fortigate_primary_network_interface_id"></a> [instance\_fortigate\_primary\_network\_interface\_id](#output\_instance\_fortigate\_primary\_network\_interface\_id) | Primary ENI ID |
| <a name="output_keypair_key_name"></a> [keypair\_key\_name](#output\_keypair\_key\_name) | Instance keypair name |
| <a name="output_network_interface_ids"></a> [network\_interface\_ids](#output\_network\_interface\_ids) | ENI IDs by interface name (point route tables at the interface that should receive the traffic) |
| <a name="output_private_ips"></a> [private\_ips](#output\_private\_ips) | Private addresses by interface name, primary first when `private_ips` was given |
| <a name="output_s3_bucket_config"></a> [s3\_bucket\_config](#output\_s3\_bucket\_config) | S3 bucket holding configuration |
| <a name="output_secretsmanager_secret_arn"></a> [secretsmanager\_secret\_arn](#output\_secretsmanager\_secret\_arn) | FortiGate admin password secret |
<!-- END_TF_DOCS -->
