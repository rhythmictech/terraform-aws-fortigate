output "eips" {
  description = "Elastic IPs associated with the firewall, keyed `<interface>/<eip>`"
  value = {
    for key, association in aws_eip_association.this : key => {
      allocation_id = association.allocation_id
      public_ip     = association.public_ip
      private_ip    = association.private_ip_address
    }
  }
}

output "iam_role_arn" {
  description = "ARN of the instance role"
  value       = aws_iam_role.this.arn
}

output "iam_role_name" {
  description = "Name of the instance role, for attaching further policies"
  value       = aws_iam_role.this.name
}

output "instance_fortigate" {
  description = "Fortigate Instance ID"
  value       = aws_instance.this.id
}

output "instance_fortigate_primary_network_interface_id" {
  description = "Primary ENI ID"
  value       = aws_instance.this.primary_network_interface_id
}

output "keypair_key_name" {
  description = "Instance keypair name"
  value       = try(module.keypair[0].key_name, null)
}

output "network_interface_ids" {
  description = "ENI IDs by interface name (point route tables at the interface that should receive the traffic)"
  value       = { for name, nic in aws_network_interface.this : name => nic.id }
}

output "private_ips" {
  description = "Private addresses by interface name, primary first when `private_ips` was given"
  value       = { for name, nic in aws_network_interface.this : name => coalescelist(nic.private_ip_list, [nic.private_ip]) }
}

output "s3_bucket_config" {
  description = "S3 bucket holding configuration"
  value       = try(aws_s3_bucket.config[0].bucket, null)
}

output "secretsmanager_secret_arn" {
  description = "FortiGate admin password secret"
  value       = var.load_default_config ? module.fortigate_password[0].secret_arn : ""
}
