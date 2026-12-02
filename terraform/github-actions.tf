variable "create_github_oidc_provider" {
  description = "Create the account's GitHub OIDC provider. Set to false before the first apply to reuse an existing provider."
  type        = bool
  default     = true
}

locals {
  github_oidc_host     = "token.actions.githubusercontent.com"
  github_oidc_url      = "https://${local.github_oidc_host}"
  github_oidc_audience = "sts.amazonaws.com"
  github_main_subject  = "repo:jinyorjin/sti120-happytail:ref:refs/heads/main"

  github_oidc_provider_arn = var.create_github_oidc_provider ? aws_iam_openid_connect_provider.github[0].arn : data.aws_iam_openid_connect_provider.github[0].arn
}

# An AWS account can have one provider for this URL. Reuse a shared provider
# through the data source so this project does not manage it.
resource "aws_iam_openid_connect_provider" "github" {
  count = var.create_github_oidc_provider ? 1 : 0

  url            = local.github_oidc_url
  client_id_list = [local.github_oidc_audience]
}

data "aws_iam_openid_connect_provider" "github" {
  count = var.create_github_oidc_provider ? 0 : 1

  url = local.github_oidc_url
}

resource "aws_iam_role" "github_actions_deploy" {
  name        = "sti120-happytail-github-actions-deploy"
  description = "Publishes the HappyTail static site from GitHub Actions on main."

  # GitHub exchanges a short-lived token for AWS role credentials. Both the
  # audience and the exact repository and branch subject must match.
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = local.github_oidc_provider_arn }
      Condition = {
        StringEquals = {
          "${local.github_oidc_host}:aud" = local.github_oidc_audience
          "${local.github_oidc_host}:sub" = local.github_main_subject
        }
      }
    }]
  })

  lifecycle {
    precondition {
      condition     = var.create_github_oidc_provider ? true : contains(data.aws_iam_openid_connect_provider.github[0].client_id_list, local.github_oidc_audience)
      error_message = "The existing GitHub OIDC provider must allow the sts.amazonaws.com audience."
    }
  }
}

resource "aws_iam_role_policy" "github_actions_deploy" {
  name = "publish-happytail"
  role = aws_iam_role.github_actions_deploy.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        # Sync compares local files against the bucket's object listing.
        Sid      = "ListWebsiteBucket"
        Effect   = "Allow"
        Action   = "s3:ListBucket"
        Resource = aws_s3_bucket.website.arn
      },
      {
        # Large uploads use multiple parts. The CLI can abort a failed upload.
        Sid      = "UploadWebsiteObjects"
        Effect   = "Allow"
        Action   = ["s3:PutObject", "s3:AbortMultipartUpload"]
        Resource = "${aws_s3_bucket.website.arn}/*"
      },
      {
        Sid      = "InvalidateWebsiteCache"
        Effect   = "Allow"
        Action   = "cloudfront:CreateInvalidation"
        Resource = aws_cloudfront_distribution.website.arn
      }
    ]
  })
}
