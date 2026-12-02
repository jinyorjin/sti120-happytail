output "s3_bucket_name" {
  description = "Name of the private bucket where you upload the files from dist."
  value       = aws_s3_bucket.website.id
}

output "cloudfront_distribution_id" {
  description = "ID of the CloudFront distribution serving the site."
  value       = aws_cloudfront_distribution.website.id
}

output "website_https_url" {
  description = "Public HTTPS URL for HappyTail."
  value       = "https://${aws_cloudfront_distribution.website.domain_name}"
}

output "github_actions_role_arn" {
  description = "IAM role ARN to set as the AWS_ROLE_ARN GitHub repository variable."
  value       = aws_iam_role.github_actions_deploy.arn
}
