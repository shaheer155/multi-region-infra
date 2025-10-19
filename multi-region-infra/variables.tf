# ---------------------------
# AWS Regions
# ---------------------------
variable "aws_region_primary" {
  description = "Primary AWS region for main resources"
  type        = string
  default     = "us-east-1"
}

variable "aws_region_secondary" {
  description = "Secondary AWS region for replication"
  type        = string
  default     = "ap-south-1"
}

# ---------------------------
# S3 Bucket Names
# ---------------------------
variable "bucket_name_primary" {
  description = "Primary S3 bucket name"
  type        = string
  default     = "shaheer-multiregion-akash1-111"
}

variable "bucket_name_secondary" {
  description = "Secondary S3 bucket name"
  type        = string
  default     = "shaheer-multiregion-akash2-222"
}

# ---------------------------
# Project Name
# ---------------------------
variable "project_name" {
  description = "Prefix used for naming other resources like IAM roles and CloudFront"
  type        = string
  default     = "multi-region-app"
}

