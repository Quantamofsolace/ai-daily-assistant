# ============================================================
# s3.tf  — STEP 5b (same time as api_gateway.tf)
# WHY: S3 hosts your HTML website for FREE.
#      The website then calls your API Gateway URL.
# COST: FREE — 5 GB storage + 20,000 GET requests/month
# ============================================================

# -------------------------------------------------------
# S3 Bucket — stores your website files (HTML, CSS, JS)
# -------------------------------------------------------
resource "aws_s3_bucket" "website" {
  # ✏️ CHANGE: bucket names must be GLOBALLY unique across all AWS
  # Add your name or random number: "ai-daily-assistant-yourname-2024"
  bucket = "${var.project_name}-website-${random_id.bucket_suffix.hex}"

  tags = {
    Name = "${var.project_name}-website"
  }
}

# Random suffix makes bucket name unique (avoids "name already taken" errors)
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# -------------------------------------------------------
# Enable static website hosting on the bucket
# -------------------------------------------------------
resource "aws_s3_bucket_website_configuration" "website" {
  bucket = aws_s3_bucket.website.id

  index_document {
    suffix = "index.html"   # default page
  }

  error_document {
    key = "index.html"   # show index.html for 404 errors too (for SPA)
  }
}

# -------------------------------------------------------
# Make bucket publicly readable (website needs to be public)
# -------------------------------------------------------
resource "aws_s3_bucket_public_access_block" "website" {
  bucket = aws_s3_bucket.website.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# Bucket policy — allows anyone to read files (public website)
resource "aws_s3_bucket_policy" "website" {
  bucket = aws_s3_bucket.website.id

  # Wait for public access block to be disabled first
  depends_on = [aws_s3_bucket_public_access_block.website]

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.website.arn}/*"
      }
    ]
  })
}

# -------------------------------------------------------
# Upload index.html to S3 automatically via Terraform
# -------------------------------------------------------
resource "aws_s3_object" "index_html" {
  bucket       = aws_s3_bucket.website.id
  key          = "index.html"
  source       = "${path.module}/../website/index.html"
  content_type = "text/html"

  # Re-upload when HTML file changes
  etag = filemd5("${path.module}/../website/index.html")

  depends_on = [aws_apigatewayv2_stage.default]
}

# -------------------------------------------------------
# Add random_id provider (needed for bucket suffix above)
# -------------------------------------------------------
terraform {
  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
  }
}
