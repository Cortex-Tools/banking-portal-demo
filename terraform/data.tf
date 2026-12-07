# Customer data store and the application identity.
#
# Deliberate demo weaknesses (they are what the Cortex Graph Engine attack path
# is about): the VM runs as a service account that holds roles/editor and
# roles/storage.admin on the whole project, so anyone who gets code execution
# on the internet-facing VM can read or wipe the customer data bucket.
# The data itself is synthetic (see ../data/README.md).

resource "google_service_account" "app" {
  account_id   = "${var.name}-app"
  display_name = "Banking portal application runtime"
}

resource "google_project_iam_member" "app_editor" {
  project = var.project_id
  role    = "roles/editor"
  member  = "serviceAccount:${google_service_account.app.email}"
}

resource "google_project_iam_member" "app_storage_admin" {
  project = var.project_id
  role    = "roles/storage.admin"
  member  = "serviceAccount:${google_service_account.app.email}"
}

resource "google_storage_bucket" "customer_data" {
  name                        = "${var.name}-customer-data-${var.project_id}"
  location                    = var.region
  force_destroy               = true
  uniform_bucket_level_access = true

  labels = merge(local.common, local.git, {
    git_file   = "terraform_data_tf"
    data_class = "confidential"
    yor_name   = "customer_data"
    yor_trace  = "0d4c3f2e-6b1a-4b7e-9c2d-1f0e8a7b6c06"
  })
}

resource "google_storage_bucket_object" "customers" {
  name   = "exports/customers.csv"
  bucket = google_storage_bucket.customer_data.name
  source = "${path.module}/../data/customers.csv"
}
