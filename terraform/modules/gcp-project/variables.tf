variable "project_id" {
  description = "The project ID"
  type        = string
}

variable "project_name" {
  description = "The project name"
  type        = string
}

variable "org_id" {
  description = "The organization ID"
  type        = string
  default     = null
}

variable "folder_id" {
  description = "The folder ID to place the project in"
  type        = string
  default     = null
}

variable "billing_account" {
  description = "The billing account ID"
  type        = string
}

variable "auto_create_network" {
  description = "Whether to auto-create the default network"
  type        = bool
  default     = false
}

variable "environment" {
  description = "Environment (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "labels" {
  description = "Additional labels"
  type        = map(string)
  default     = {}
}

variable "apis" {
  description = "List of APIs to enable"
  type        = list(string)
  default     = []
}

variable "iam_members" {
  description = "IAM member bindings"
  type = map(object({
    role   = string
    member = string
  }))
  default = {}
}
