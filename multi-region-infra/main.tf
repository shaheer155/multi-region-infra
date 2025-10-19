terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
  required_version = ">= 1.3.0"
}

# ---------------------------
# Providers
# ---------------------------
provider "aws" {
  region = var.aws_region_primary
}

provider "aws" {
  alias  = "secondary"
  region = var.aws_region_secondary
}

# ---------------------------
# Primary S3 bucket
# ---------------------------
resource "aws_s3_bucket" "primary_site" {
  bucket = var.bucket_name_primary
}

resource "aws_s3_bucket_website_configuration" "primary_site" {
  bucket = aws_s3_bucket.primary_site.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

resource "aws_s3_bucket_versioning" "primary" {
  bucket = aws_s3_bucket.primary_site.id
  versioning_configuration {
    status = "Enabled"
  }
}

# ---------------------------
# Secondary S3 bucket
# ---------------------------
resource "aws_s3_bucket" "secondary_site" {
  provider = aws.secondary
  bucket   = var.bucket_name_secondary
}

resource "aws_s3_bucket_versioning" "secondary" {
  provider = aws.secondary
  bucket   = aws_s3_bucket.secondary_site.id
  versioning_configuration {
    status = "Enabled"
  }
}

# ---------------------------
# IAM Role for replication
# ---------------------------
resource "aws_iam_role" "replication_role" {
  name = "${var.project_name}-replication-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "s3.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })
}

# ---------------------------
# IAM Policy for replication
# ---------------------------
resource "aws_iam_role_policy" "replication_policy" {
  name = "${var.project_name}-replication-policy"
  role = aws_iam_role.replication_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetReplicationConfiguration",
          "s3:ListBucket"
        ]
        Resource = [
          aws_s3_bucket.primary_site.arn
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObjectVersion",
          "s3:GetObjectVersionAcl"
        ]
        Resource = [
          "${aws_s3_bucket.primary_site.arn}/*"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ReplicateObject",
          "s3:ReplicateDelete"
        ]
        Resource = [
          "${aws_s3_bucket.secondary_site.arn}/*"
        ]
      }
    ]
  })
}

# ---------------------------
# Replication Configuration
# ---------------------------
resource "aws_s3_bucket_replication_configuration" "replication" {
  depends_on = [
    aws_s3_bucket_versioning.primary,
    aws_s3_bucket_versioning.secondary
  ]

  role   = aws_iam_role.replication_role.arn
  bucket = aws_s3_bucket.primary_site.id

  rule {
    id     = "replicate-all"
    status = "Enabled"

    destination {
      bucket        = aws_s3_bucket.secondary_site.arn
      storage_class = "STANDARD"
    }
  }
}

# ---------------------------
# CloudFront Distribution
# ---------------------------
resource "aws_cloudfront_distribution" "cdn" {
origin {
  domain_name = "shaheer-multiregion-akash1-111.s3-website-us-east-1.amazonaws.com"
  origin_id   = "primaryS3Origin"

  custom_origin_config {
    http_port              = 80
    https_port             = 443
    origin_protocol_policy = "http-only"
    origin_ssl_protocols   = ["TLSv1.2"]
  }
}


  enabled             = true
  is_ipv6_enabled     = true
  comment             = "CloudFront for ${var.project_name}"
  default_root_object = "index.html"

  default_cache_behavior {
    allowed_methods  = ["GET", "HEAD"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = "primaryS3Origin"

    viewer_protocol_policy = "redirect-to-https"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

# ---------------------------
# Outputs
# ---------------------------
output "primary_bucket_name" {
  value = aws_s3_bucket.primary_site.bucket
}

output "secondary_bucket_name" {
  value = aws_s3_bucket.secondary_site.bucket
}

output "cloudfront_domain_name" {
  value = aws_cloudfront_distribution.cdn.domain_name
}
