output "admin_password_secret_arn" {
  description = "Secrets Manager secret holding the generated admin password"
  value       = module.firewall.secretsmanager_secret_arn
}

output "eips" {
  description = "Elastic IPs on the firewall and the private address each maps to"
  value       = module.firewall.eips
}

output "instance_id" {
  description = "The FortiGate instance"
  value       = module.firewall.instance_fortigate
}

output "private_ips" {
  description = "Private addresses by interface"
  value       = module.firewall.private_ips
}
