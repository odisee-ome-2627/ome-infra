terraform {
  required_version = ">= 1.8"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.0"
    }
  }
}

# Logs in with your Application Default Credentials (gcloud auth application-default login).
provider "google" {
  project = "ome-production"
  region  = "europe-west1"
}