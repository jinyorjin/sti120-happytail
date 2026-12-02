variable "aws_region" {
  description = "AWS region where the website files are stored in S3. CloudFront is global."
  type        = string
  default     = "ap-southeast-4"
}

variable "bucket_name_prefix" {
  description = "Beginning of the S3 bucket name. The provider appends a unique suffix."
  type        = string
  default     = "sti120-happytail-"
}
