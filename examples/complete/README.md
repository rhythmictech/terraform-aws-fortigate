# complete example

A self-contained build for trying the module in a sandbox account. It creates
its own VPC, subnets and security groups, and an on-demand FortiGate with an
inside interface and an outside interface that carries two public addresses:
one the module allocates and one existing Elastic IP on a secondary private
address.

```bash
terraform init
terraform apply -var config_bucket_name=<a globally unique bucket name>
```

The account must be subscribed to the FortiGate on-demand listing in AWS
Marketplace. The licence is billed by the hour.

## What to check

1. The plan finds an image (`data.aws_ami.fortigate`).
2. The instance boots and loads the default config with IMDSv2 required: log
   in on the inside address with the password from `admin_password_secret_arn`.
   Nothing outside the VPC can reach the admin ports, so use Session Manager
   port forwarding from another instance in the VPC, or a temporary rule.
3. `get system interface` on the FortiGate shows `port1` and `port2` with DHCP
   addresses, and admin access only on `port2` (inside).
4. Both entries in the `eips` output have a public address.

## Tearing down

The module sets `prevent_destroy` on the instance, so `terraform destroy` stops
there by design. To remove a test build, terminate the instance in the console,
run `terraform state rm module.firewall.aws_instance.this`, then
`terraform destroy`.
