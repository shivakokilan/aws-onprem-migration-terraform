# On-Premises to AWS Enterprise Workload Migration & DR (Terraform)
[![Terraform CI Validation](https://github.com/shivakokilan/aws-onprem-migration-terraform/actions/workflows/terraform-validate.yml/badge.svg)](https://github.com/shivakokilan/aws-onprem-migration-terraform/actions/workflows/terraform-validate.yml)
End-to-end Infrastructure as Code (IaC) and runbook template for migrating legacy on-premises workloads (VMware/Windows Server & ERP databases) to AWS using **AWS Application Migration Service (MGN)**, **AWS Database Migration Service (DMS)**, and **Amazon FSx**, with zero-downtime cutover guardrails.

## Migration Architecture & Cutover Flow

```mermaid
flowchart LR
    subgraph OnPrem["On-Premises Data Center (VMware / Windows)"]
        APP_SRC["Legacy App Servers<br/>(VMware / Hyper-V)"]
        DB_SRC["On-Prem ERP Database<br/>(SQL Server / Oracle)"]
        FILE_SRC["Windows File Shares"]
    end

    subgraph Migration["AWS Migration & Replication Layer"]
        MGN["AWS Application Migration<br/>Service (MGN)"]
        DMS["AWS Database Migration<br/>Service (DMS - CDC)"]
        DSYNC["AWS DataSync"]
    end

    subgraph TargetAWS["Target AWS Cloud Landing Zone (Multi-AZ)"]
        EC2_TGT["Amazon EC2 Auto Scaling<br/>(Target App Tier)"]
        RDS_TGT["Amazon RDS Multi-AZ<br/>(Encrypted Database)"]
        FSX_TGT["Amazon FSx for Windows<br/>File Server"]
        CW["CloudWatch & AWS Config<br/>(Cutover Validation & Governance)"]
    end

    APP_SRC ==>|Block-Level Continuous Replication| MGN --> EC2_TGT
    DB_SRC ==>|Full Load + Change Data Capture| DMS --> RDS_TGT
    FILE_SRC ==>|Encrypted SMB Sync| DSYNC --> FSX_TGT
    EC2_TGT --- CW
    RDS_TGT --- CW
```

## Phased Enterprise Migration Methodology
1. **Discovery & Landing Zone Readiness:** Provision isolated target subnets, security groups, KMS encryption keys, and IAM least-privilege migration roles via Terraform.
2. **Continuous Replication (Zero-Downtime):** Install AWS MGN replication agents on source VMs and configure AWS DMS Change Data Capture (CDC) for continuous database synchronization.
3. **Non-Disruptive Cutover Testing:** Launch isolated test instances in a staging subnet to validate application connectivity, Active Directory domain join, and latency before production cutover.
4. **Production Cutover & Decommission:** Execute DNS/Route 53 switchover during a brief maintenance window, verify CloudWatch health checks, and decommission legacy hardware.

## Quick Start

```bash
# Initialize Terraform modules
terraform init

# Validate migration target infrastructure plan
terraform plan -var="environment=migration-prod"

# Provision target AWS landing zone resources
terraform apply -auto-approve
```
