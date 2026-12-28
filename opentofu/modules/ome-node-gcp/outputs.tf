output "public_ip" {
  description = "Fixed public address of the node. Point the node's DNS name (dns_name) at it."
  value       = google_compute_address.node.address
}

output "name" {
  description = "Name of the VM."
  value       = google_compute_instance.node.name
}

output "ssh_command" {
  description = "Command to log in on the VM with your Google account."
  value       = "gcloud compute ssh ${google_compute_instance.node.name} --zone ${var.zone} --project ${var.project_id}"
}
