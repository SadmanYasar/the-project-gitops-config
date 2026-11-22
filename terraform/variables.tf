variable "project_id" {
  description = "Google Cloud Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region"
  type        = string
  default     = "asia-south1"
}

variable "zone" {
  description = "GCP Zone for zonal GKE cluster"
  type        = string
  default     = "asia-south1-a"
}

variable "cluster_name" {
  description = "Name of the GKE cluster"
  type        = string
  default     = "dwk-cluster"
}

variable "node_count" {
  description = "Number of worker nodes in the default node pool when autoscaling is disabled. Set to 0 to pause compute billing."
  type        = number
  default     = 0
}

variable "enable_autoscaling" {
  description = "Whether node pool autoscaling is enabled. Set to false with node_count = 0 to stop the cluster."
  type        = bool
  default     = false
}

variable "min_node_count" {
  description = "Minimum node count when autoscaling is enabled"
  type        = number
  default     = 3
}

variable "max_node_count" {
  description = "Maximum node count when autoscaling is enabled"
  type        = number
  default     = 6
}

variable "machine_type" {
  description = "Machine type for the GKE worker nodes"
  type        = string
  default     = "e2-small"
}

variable "disk_size_gb" {
  description = "Disk size per node in GB (keeps below regional quota limits)"
  type        = number
  default     = 32
}

variable "backup_bucket_name" {
  description = "GCS bucket name for database backups"
  type        = string
}

variable "artifact_repository_id" {
  description = "Artifact Registry Docker repository ID"
  type        = string
  default     = "my-artifact"
}
