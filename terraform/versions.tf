terraform {
  # local state; tools/rebuild passes -backend-config=path=... (one state per project)
  backend "local" {}
  required_version = ">= 1.5"
  required_providers {
    google = { source = "hashicorp/google", version = ">= 5.0" }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}
