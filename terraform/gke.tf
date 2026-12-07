# ── Kubernetes runtime (GKE) ──────────────────────────────────────────────
# Cortex links registry -> runtime images by manifest digest. Kubernetes reports the
# manifest digest of running images (plain Docker on a VM does not), which is what
# makes the native code-to-cloud lineage work. Small zonal cluster, one node.

resource "google_container_cluster" "gke" {
  name                     = "${var.name}-gke"
  location                 = var.zone
  network                  = google_compute_network.vpc.id
  subnetwork               = google_compute_subnetwork.subnet.id
  remove_default_node_pool = true
  initial_node_count       = 1
  deletion_protection      = false
  release_channel { channel = "STABLE" }
  ip_allocation_policy {}
  resource_labels = merge(local.common, local.git, { git_file = "terraform_gke_tf",
    env       = "production"
    yor_trace = "0d4c3f2e-6b1a-4b7e-9c2d-1f0e8a7b6c04"
  })
  depends_on = [google_project_service.apis]
}

resource "google_container_node_pool" "nodes" {
  name       = "${var.name}-pool"
  cluster    = google_container_cluster.gke.id
  location   = var.zone
  node_count = 1
  management {
    auto_repair  = true
    auto_upgrade = true
  }
  node_config {
    machine_type = var.gke_machine_type
    # Ubuntu + containerd: standard containerd layout that Cortex agentless scanning maps to
    # runtime images by manifest digest (COS nodes: app packages were attributed to the host only).
    image_type      = "UBUNTU_CONTAINERD"
    disk_size_gb    = 30
    service_account = "${data.google_project.this.number}-compute@developer.gserviceaccount.com"
    oauth_scopes    = ["https://www.googleapis.com/auth/cloud-platform"]
    labels          = { app = "banking-portal", env = "production" }
    resource_labels = merge(local.common, local.git, { git_file = "terraform_gke_tf", env = "production", yor_trace = "0d4c3f2e-6b1a-4b7e-9c2d-1f0e8a7b6c05" })
    tags            = ["${var.name}-gke-node"]
  }
}

# The CI service account deploys the application to the cluster (GitHub Actions CD).
resource "google_project_iam_member" "ci_gke_deployer" {
  project = var.project_id
  role    = "roles/container.admin" # installs the Cortex agent (cluster roles) and deploys the app
  member  = "serviceAccount:${google_service_account.ci_pusher.email}"
}

output "gke_cluster" { value = google_container_cluster.gke.name }
