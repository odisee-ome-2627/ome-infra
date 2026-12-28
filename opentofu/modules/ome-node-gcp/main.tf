# Compute Engine (VMs, addresses, firewalls) is off in a new project.
resource "google_project_service" "compute" {
  project = var.project_id
  service = "compute.googleapis.com"

  # Keep the API on when this module is removed: other things in the project may use it.
  disable_on_destroy = false
}

# Identity-Aware Proxy: the only way in for SSH (gcloud compute ssh --tunnel-through-iap).
resource "google_project_service" "iap" {
  project            = var.project_id
  service            = "iap.googleapis.com"
  disable_on_destroy = false
}

# An own network instead of "default", whose rules allow SSH and RDP from anywhere.
# A new network starts closed: only the firewall rules below let traffic in.
resource "google_compute_network" "node" {
  project                 = var.project_id
  name                    = "${var.name}-net"
  auto_create_subnetworks = false

  depends_on = [google_project_service.compute]
}

resource "google_compute_subnetwork" "node" {
  project       = var.project_id
  name          = "${var.name}-subnet"
  region        = var.region
  network       = google_compute_network.node.id
  ip_cidr_range = "10.10.0.0/24"
}

# A fixed public address: peers trust the node by its name and address, so it must not
# change when the VM is stopped or rebuilt.
resource "google_compute_address" "node" {
  project = var.project_id
  name    = "${var.name}-ip"
  region  = var.region

  depends_on = [google_project_service.compute]
}

resource "google_compute_instance" "node" {
  project      = var.project_id
  name         = var.name
  zone         = var.zone
  machine_type = var.machine_type

  # The firewall rules apply to VMs with this tag.
  tags = [var.name]

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-13" # Latest Debian 13 (trixie) image
      size  = var.disk_size_gb
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.node.id
    # 1-to-1 NAT between the fixed address and the VM, in both directions.
    access_config {
      nat_ip = google_compute_address.node.address
    }
  }

  metadata = {
    # SSH with your Google account (gcloud compute ssh), no SSH keys to manage.
    enable-oslogin = "TRUE"
  }

  # Secure Boot: the VM only boots a signed bootloader and kernel.
  shielded_instance_config {
    enable_secure_boot = true
  }

  # No service_account block on purpose: the VM gets no rights in the Google project.

  # Changing the machine type needs a stop; allow OpenTofu to do it.
  allow_stopping_for_update = true

  # The node's data (Docker volumes) is on the boot disk, so the VM must not be deleted by
  # mistake: Google refuses the delete, and OpenTofu refuses a plan that would destroy it.
  # To really delete it: set deletion_protection to false and remove prevent_destroy first.
  deletion_protection = true

  lifecycle {
    prevent_destroy = true
    # A newer Debian 13 image in the family is not a reason to rebuild the VM.
    ignore_changes = [boot_disk[0].initialize_params[0].image]
  }
}

# NNTP only from the peers. On the VM, the node's own nftables rules (ome_nntp) check
# the peers again: two locks, so one mistake does not open the node.
# No peers yet: no rule, so port 119 stays closed.
resource "google_compute_firewall" "nntp" {
  count         = length(var.peer_ips) > 0 ? 1 : 0
  project       = var.project_id
  name          = "${var.name}-allow-nntp"
  network       = google_compute_network.node.id
  direction     = "INGRESS"
  source_ranges = var.peer_ips
  target_tags   = [var.name]

  allow {
    protocol = "tcp"
    ports    = ["119"]
  }
}

# SSH only from the administrators.
resource "google_compute_firewall" "ssh" {
  project       = var.project_id
  name          = "${var.name}-allow-ssh"
  network       = google_compute_network.node.id
  direction     = "INGRESS"
  source_ranges = var.ssh_source_ranges
  target_tags   = [var.name]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

# Ping from anywhere, so peers and admins can check that the node is up. Only ICMP:
# no port is opened by this rule.
resource "google_compute_firewall" "icmp" {
  project       = var.project_id
  name          = "${var.name}-allow-icmp"
  network       = google_compute_network.node.id
  direction     = "INGRESS"
  source_ranges = ["0.0.0.0/0"]
  target_tags   = [var.name]

  allow {
    protocol = "icmp"
  }
}
