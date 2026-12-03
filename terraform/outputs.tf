output "project_number" { value = data.google_project.this.number }
output "vm_name" { value = google_compute_instance.vm.name }
output "vm_external_ip" { value = google_compute_address.ip.address }
output "image" { value = local.image }
output "workload_identity_provider" { value = google_iam_workload_identity_pool_provider.github.name }
output "ci_service_account" { value = google_service_account.ci_pusher.email }
