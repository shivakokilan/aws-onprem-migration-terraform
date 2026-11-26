terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
      Engineer    = "Sivagnanam-Kokilan"
    }
  }
}

# 1. KMS Customer Managed Key for Migration Encryption at Rest
resource "aws_kms_key" "migration_kms" {
  description             = "KMS key for AWS MGN, DMS, and RDS migration encryption"
  deletion_window_in_days = 10
  enable_key_rotation     = true
}

# 2. Target VPC & Isolated Migration Subnets
resource "aws_vpc" "migration_vpc" {
  cidr_block           = "10.20.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-target-vpc"
  }
}

resource "aws_subnet" "target_private_a" {
  vpc_id            = aws_vpc.migration_vpc.id
  cidr_block        = "10.20.1.0/24"
  availability_zone = "${var.aws_region}a"

  tags = {
    Name = "${var.project_name}-private-subnet-a"
  }
}

resource "aws_subnet" "target_private_b" {
  vpc_id            = aws_vpc.migration_vpc.id
  cidr_block        = "10.20.2.0/24"
  availability_zone = "${var.aws_region}b"

  tags = {
    Name = "${var.project_name}-private-subnet-b"
  }
}

# 3. AWS DMS Replication Instance (Continuous Database Sync)
resource "aws_dms_replication_subnet_group" "dms_subnets" {
  replication_subnet_group_description = "Private subnets for AWS DMS replication"
  replication_subnet_group_id          = "${var.project_name}-dms-subnet-group"
  subnet_ids                           = [aws_subnet.target_private_a.id, aws_subnet.target_private_b.id]
}

resource "aws_dms_replication_instance" "erp_migrator" {
  replication_instance_id     = "${var.project_name}-dms-instance"
  replication_instance_class  = "dms.t3.medium"
  allocated_storage           = 100
  multi_az                    = true
  publicly_accessible         = false
  kms_key_arn                 = aws_kms_key.migration_kms.arn
  replication_subnet_group_id = aws_dms_replication_subnet_group.dms_subnets.id

  tags = {
    Name = "${var.project_name}-erp-dms"
  }
}

# 4. Target Multi-AZ Amazon RDS Instance & Secrets Manager Integration
resource "aws_db_subnet_group" "rds_subnets" {
  name       = "${var.project_name}-rds-subnets"
  subnet_ids = [aws_subnet.target_private_a.id, aws_subnet.target_private_b.id]
}

resource "aws_db_instance" "target_erp_db" {
  identifier                  = "${var.project_name}-erp-db"
  engine                      = "sqlserver-se"
  engine_version              = "15.00.4385.2.v1"
  instance_class              = var.db_instance_class
  allocated_storage           = 200
  storage_type                = "gp3"
  storage_encrypted           = true
  kms_key_id                  = aws_kms_key.migration_kms.arn
  username                    = var.db_master_username
  manage_master_user_password = true
  multi_az                    = true
  db_subnet_group_name        = aws_db_subnet_group.rds_subnets.name
  skip_final_snapshot         = true
}

# 5. Cutover Monitoring & Alarming (CloudWatch)
resource "aws_cloudwatch_metric_alarm" "dms_cpu_high" {
  alarm_name          = "${var.project_name}-dms-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/DMS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_description   = "Alerts migration team if DMS replication instance CPU exceeds 80%"

  dimensions = {
    ReplicationInstanceIdentifier = aws_dms_replication_instance.erp_migrator.replication_instance_id
  }
}
