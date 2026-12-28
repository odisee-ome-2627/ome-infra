variable "project_id" {
  description = "Google Cloud project to create the node in."
  type        = string
}

variable "name" {
  description = "Name of the node, used for the VM, its address and its firewall rules."
  type        = string
}

variable "region" {
  description = "Region of the node and its static address."
  type        = string
  default     = "europe-west1" # Belgium
}

variable "zone" {
  description = "Zone of the VM, inside the region."
  type        = string
  default     = "europe-west1-b"
}

variable "machine_type" {
  description = "VM size. e2-small (2 GB) is enough for NNTP only; use e2-medium (4 GB) for the full node."
  type        = string
  default     = "e2-small"
}

variable "disk_size_gb" {
  description = "Boot disk size in GB. Docker images and articles live on it."
  type        = number
  default     = 20
}

variable "peer_ips" {
  description = "Addresses of the peers that may connect to NNTP (port 119)."
  type        = list(string)
}

variable "ssh_source_ranges" {
  description = "Addresses (CIDR) that may connect to SSH (port 22), e.g. your own public IP."
  type        = list(string)
}
