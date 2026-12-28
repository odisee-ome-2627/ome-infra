output "public_ip" {
  description = "Fixed public address of the node. Point the node's DNS name (dns_name) at it."
  value       = module.prod_1.public_ip
}

output "ssh_command" {
  description = "Log in on the VM (add --tunnel-through-iap: SSH only goes through IAP)."
  value       = "${module.prod_1.ssh_command} --tunnel-through-iap"
}
