# ============================================================
# main.tf  — STEP 2
# WHY SECOND: This tells Terraform which cloud (AWS) to use
#             and which region (Mumbai ap-south-1).
#             Without this, nothing else works.
# ============================================================

# Terraform version requirement
terraform {
  required_version = ">= 1.3.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"   # use latest AWS provider v5
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.0"   # used to zip Lambda code
    }
  }

  # ✏️ OPTIONAL: uncomment below to store terraform state in S3
  # (useful if working in team, keep commented for solo project)
  # backend "s3" {
  #   bucket = "your-terraform-state-bucket"   # change this
  #   key    = "ai-assistant/terraform.tfstate"
  #   region = "ap-south-1"
  # }
}

# -------------------------------------------------------
# AWS Provider — connects Terraform to your AWS account
# -------------------------------------------------------
provider "aws" {
  region = var.aws_region   # reads from variables.tf = ap-south-1

  # ✏️ CHANGE THIS: add your AWS credentials
  # Option 1 (recommended): set environment variables
  #   export AWS_ACCESS_KEY_ID="your-key"
  #   export AWS_SECRET_ACCESS_KEY="your-secret"
  #
  # Option 2: add directly here (NOT recommended — security risk)
  # access_key = "your-access-key"
  # secret_key = "your-secret-key"

  # Tags applied to ALL resources automatically
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "production"
      Region      = var.aws_region
      ManagedBy   = "terraform"
    }
  }
}
