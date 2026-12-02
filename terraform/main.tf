locals {
  s3_origin_id = "happytail-s3"
}

# Store the built Vite files in a private S3 bucket.
resource "aws_s3_bucket" "website" {
  bucket_prefix = var.bucket_name_prefix
}

resource "aws_s3_bucket_ownership_controls" "website" {
  bucket = aws_s3_bucket.website.id

  # The bucket owner owns every uploaded object, and object ACLs are disabled.
  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_public_access_block" "website" {
  bucket = aws_s3_bucket.website.id

  block_public_acls       = true
  ignore_public_acls      = true
  block_public_policy     = true
  restrict_public_buckets = true
}

# CloudFront signs every request to the private S3 origin.
resource "aws_cloudfront_origin_access_control" "website" {
  name                              = aws_s3_bucket.website.id
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_cloudfront_distribution" "website" {
  enabled         = true
  is_ipv6_enabled = true
  comment         = "HappyTail portfolio website"

  # Vue Router uses hash history. For /#/products, the browser requests /
  # and Vue Router reads the fragment after index.html loads.
  default_root_object = "index.html"

  # Use the lowest CloudFront price class. Australian visitors may be
  # served from a more distant edge location.
  price_class = "PriceClass_100"

  origin {
    # OAC uses the regular regional S3 endpoint.
    domain_name              = aws_s3_bucket.website.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.website.id
    origin_id                = local.s3_origin_id
  }

  default_cache_behavior {
    target_origin_id       = local.s3_origin_id
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    compress               = true

    # AWS managed CachingOptimized policy for static content.
    cache_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # Use the AWS certificate for the generated cloudfront.net hostname.
  viewer_certificate {
    cloudfront_default_certificate = true
  }
}

# This bucket policy grants read-only access to one CloudFront distribution.
# Uploads use your existing AWS identity and its IAM permissions.
resource "aws_s3_bucket_policy" "website" {
  bucket = aws_s3_bucket.website.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowCloudFrontRead"
        Effect    = "Allow"
        Principal = { Service = "cloudfront.amazonaws.com" }
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.website.arn}/*"
        Condition = {
          StringEquals = {
            "AWS:SourceArn" = aws_cloudfront_distribution.website.arn
          }
        }
      }
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.website]
}
