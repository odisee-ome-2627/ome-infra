module "prod_1" {
  source = "../modules/ome-node-gcp"

  project_id = "ome-production"
  name       = "ome-prod-1"

  # SSH only through Google's Identity-Aware Proxy: log in with
  # gcloud compute ssh ... --tunnel-through-iap. No personal IP in Git.
  ssh_source_ranges = ["35.235.240.0/20"]

  # The peers that may push articles to this node (port 119).
  peer_ips = []
}
