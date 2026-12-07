# Online Banking Portal demo infrastructure.
# Every resource carries a yor_trace label (YOR) so Cortex Cloud can trace the
# running cloud asset back to this file (infrastructure code-to-cloud lineage).

data "google_project" "this" {}

locals {
  image   = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.images.repository_id}/banking-portal-demo:latest"
  pool_id = "${var.name}-github"
  common  = { app = "banking-portal", purpose = "cortex-demo", managed_by = "terraform" }

  # Yor git tags (yor tag --tag-groups git): who last changed the code that
  # created the resource, in which repo/file. GCP label values are lowercase.
  git = {
    git_org              = "cortex-tools"
    git_repo             = "banking-portal-demo"
    git_modifiers        = "abdelhoum"
    git_last_modified_by = "ahoumair_paloaltonetworks_com"
    git_last_modified_at = "2026-12-08_10_00_00"
    git_commit           = "2740489c"
  }
}

resource "google_project_service" "apis" {
  for_each           = toset(["compute.googleapis.com", "artifactregistry.googleapis.com", "iam.googleapis.com", "iamcredentials.googleapis.com", "sts.googleapis.com"])
  service            = each.value
  disable_on_destroy = false
}

# ── Container registry (scanned natively by Cortex registry scanning) ────────
resource "google_artifact_registry_repository" "images" {
  location      = var.region
  repository_id = var.name
  format        = "DOCKER"
  description   = "Banking portal demo images (Cortex demo)"
  labels = merge(local.common, local.git, {
    git_file  = "terraform_main_tf"
    yor_name  = "images"
    yor_trace = "0d4c3f2e-6b1a-4b7e-9c2d-1f0e8a7b6c01"
  })
  depends_on = [google_project_service.apis]
}

# ── Keyless CI push: GitHub OIDC -> service account (no key anywhere) ────────
resource "google_service_account" "ci_pusher" {
  account_id   = "${var.name}-ci-pusher"
  display_name = "banking-portal-demo CI image pusher"
}

resource "google_artifact_registry_repository_iam_member" "ci_writer" {
  location   = google_artifact_registry_repository.images.location
  repository = google_artifact_registry_repository.images.name
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${google_service_account.ci_pusher.email}"
}

resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = local.pool_id
  display_name              = "GitHub Actions"
  depends_on                = [google_project_service.apis]
}

resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-repo"
  display_name                       = "GitHub repository"
  attribute_mapping = {
    "google.subject"             = "assertion.sub"
    "attribute.repository"       = "assertion.repository"
    "attribute.repository_owner" = "assertion.repository_owner"
  }
  attribute_condition = "assertion.repository == '${var.github_repository}'"
  oidc { issuer_uri = "https://token.actions.githubusercontent.com" }
}

resource "google_service_account_iam_member" "wif_user" {
  service_account_id = google_service_account.ci_pusher.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/${var.github_repository}"
}

# ── Runtime: internet-exposed VM pulling the latest image ────────────────────
resource "google_compute_network" "vpc" {
  name                    = "${var.name}-vpc"
  auto_create_subnetworks = false
  depends_on              = [google_project_service.apis]
}

resource "google_compute_subnetwork" "subnet" {
  name          = "${var.name}-subnet"
  network       = google_compute_network.vpc.id
  region        = var.region
  ip_cidr_range = "10.60.0.0/24"
}

resource "google_compute_firewall" "http" {
  name          = "${var.name}-allow-http"
  network       = google_compute_network.vpc.name
  direction     = "INGRESS"
  source_ranges = ["0.0.0.0/0"] # intentionally exposed: internet-exposure demo
  target_tags   = ["${var.name}-web"]
  allow {
    protocol = "tcp"
    ports    = ["80"]
  }
}

resource "google_compute_address" "ip" {
  name   = "${var.name}-ip"
  region = var.region
  labels = merge(local.common, local.git, {
    git_file  = "terraform_main_tf"
    yor_name  = "ip"
    yor_trace = "0d4c3f2e-6b1a-4b7e-9c2d-1f0e8a7b6c02"
  })
}

resource "google_artifact_registry_repository_iam_member" "vm_reader" {
  location   = google_artifact_registry_repository.images.location
  repository = google_artifact_registry_repository.images.name
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${data.google_project.this.number}-compute@developer.gserviceaccount.com"
}

resource "google_compute_instance" "vm" {
  name         = "${var.name}-prod-01"
  zone         = var.zone
  machine_type = var.machine_type
  tags         = ["${var.name}-web"]

  allow_stopping_for_update = true
  labels = merge(local.common, local.git, {
    env       = "production"
    git_file  = "terraform_main_tf"
    yor_name  = "vm"
    yor_trace = "0d4c3f2e-6b1a-4b7e-9c2d-1f0e8a7b6c03"
  })

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
      size  = 20
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet.id
    access_config { nat_ip = google_compute_address.ip.address }
  }

  service_account {
    # Demo weakness: over-privileged identity (editor + storage.admin), full API scope.
    email  = google_service_account.app.email
    scopes = ["https://www.googleapis.com/auth/cloud-platform"]
  }

  metadata = {
    startup-script = templatefile("${path.module}/../deploy/startup.sh.tftpl", { image = local.image, registry = "${var.region}-docker.pkg.dev" })
  }

  depends_on = [google_artifact_registry_repository_iam_member.vm_reader, google_project_iam_member.app_editor]
}
