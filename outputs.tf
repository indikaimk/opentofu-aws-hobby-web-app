// Defines output values that OpenTofu will display after a successful apply.

output "vpc_id" {
  description = "The ID of the created VPC."
  value       = aws_vpc.main.id
}

output "s3_bucket_name" {
  description = "The name of the S3 bucket created."
  value       = aws_s3_bucket.static_assets.bucket
}

output "cloudfront_domain_name" {
  description = "The main domain name of the CloudFront distribution (for S3 content)."
  value       = aws_cloudfront_distribution.s3_distribution.domain_name
}

# output "ec2_cloudfront_url" {
#   description = "The CloudFront URL for the EC2-backed application path (/app/)."
#   value       = "https://${aws_cloudfront_distribution.s3_distribution.domain_name}/app/index.html"
# }

output "ec2_iam_role_arn" {
  description = "The ARN of the IAM Role attached to the EC2 instance for S3 access."
  value       = aws_iam_role.ec2_s3_writer_role.arn
}

output "ebs_volume_1_id" {
  description = "The ID of the first EBS volume (8GB)."
  value       = aws_ebs_volume.web_server_volume_1.id
}

output "ebs_volume_2_id" {
  description = "The ID of the second EBS volume (12GB)."
  value       = aws_ebs_volume.web_server_volume_2.id
}

output "ec2_public_ip" {
  description = "The public IP address of the EC2 instance."
  value       = aws_eip.web_server_eip.public_ip // This correctly references the EIP's public IP
}