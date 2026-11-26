variable "aws_region" {
  description = "Target AWS region for workload migration"
  type        = string
  default     = "me-central-1" # UAE (Dubai) Region
}

variable "project_name" {
  description = "Migration project identifier"
  type        = string
  default     = "onprem-to-aws-migration"
}

variable "environment" {
  description = "Target environment name"
  type        = string
  default     = "prod"
}

variable "db_instance_class" {
  description = "Target Amazon RDS instance size for migrated ERP database"
  type        = string
  default     = "db.m6i.large"
}

variable "db_master_username" {
  description = "Master administrator username for target RDS instance"
  type        = string
  default     = "admin_migrated"
}
