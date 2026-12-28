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

  # The Billing Budgets API needs a quota project when you log in as a user (ADC).
  user_project_override = true
  billing_project       = "ome-production"
}
