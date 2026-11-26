output "target_vpc_id" {
  description = "Target AWS VPC ID for migrated workloads"
  value       = aws_vpc.migration_vpc.id
}

output "dms_replication_instance_arn" {
  description = "ARN of the Multi-AZ AWS DMS Replication Instance"
  value       = aws_dms_replication_instance.erp_migrator.replication_instance_arn
}

output "target_rds_endpoint" {
  description = "Endpoint for the migrated Multi-AZ ERP Database"
  value       = aws_db_instance.target_erp_db.endpoint
}
