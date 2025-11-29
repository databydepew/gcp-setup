# GCP Project Module
# Creates a GCP project with standard configuration

resource "google_project" "project" {
  name            = var.project_name
  project_id      = var.project_id
  org_id          = var.org_id
  folder_id       = var.folder_id
  billing_account = var.billing_account

  auto_create_network = var.auto_create_network

  labels = merge(
    {
      managed_by  = "terraform"
      environment = var.environment
    },
    var.labels
  )
}

# Enable required APIs
resource "google_project_service" "services" {
  for_each = toset(var.apis)

  project = google_project.project.project_id
  service = each.key

  disable_on_destroy         = false
  disable_dependent_services = false
}

# Default IAM bindings
resource "google_project_iam_member" "members" {
  for_each = var.iam_members

  project = google_project.project.project_id
  role    = each.value.role
  member  = each.value.member
}
