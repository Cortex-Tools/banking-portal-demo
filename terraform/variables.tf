variable "project_id" {
  description = "GCP project hosting the demo (lab projects are short-lived: re-apply in a new project)."
  type        = string
}

variable "region" {
  type    = string
  default = "europe-west9"
}

variable "zone" {
  type    = string
  default = "europe-west9-a"
}

variable "github_repository" {
  description = "Only this GitHub repository may push images (Workload Identity Federation condition)."
  type        = string
  default     = "Cortex-Tools/banking-portal-demo"
}

variable "name" {
  description = "Prefix for every resource (lets a second copy live in the same project)."
  type        = string
  default     = "banking-portal"
}

variable "machine_type" {
  type    = string
  default = "e2-medium"
}

variable "gke_machine_type" {
  description = "GKE node size (the Cortex container agent needs CPU headroom next to GKE system pods)."
  type        = string
  default     = "e2-standard-2"
}
