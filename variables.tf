// variables.tf
// Defines input variables for the configuration.
// These allow you to customize the deployment without editing the main code.

variable "aws_region" {
  description = "The AWS region to deploy resources into."
  type        = string
  default     = "us-east-2" //Ohio
}

variable "project_name" {
  description = "A unique name for your project, used for resource tagging."
  type        = string
  default     = "opentofu-demo"
}

variable "vpc_cidr_block" {
  description = "The CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"
}

variable "private_subnet_cidr_block" {
  description = "The CIDR block for the private subnet."
  type        = string
  default     = "10.0.1.0/24"
}

variable "ami_id" {
  description = "The AMI ID for the EC2 instance (Amazon Linux 2 LTS HVM, SSD Volume Type)."
  type        = string
  // This AMI ID is for Amazon Linux 2 in us-east-1. You might need to change it for other regions.
  default     = "ami-053b0d53c279acc90"
}

variable "instance_type" {
  description = "The instance type for the EC2 instance."
  type        = string
  default     = "t2.micro"
}

variable "s3_bucket_name" {
  description = "A globally unique name for the S3 bucket."
  type        = string
  // IMPORTANT: This must be globally unique across ALL AWS S3 buckets.
  // Consider appending a random string or using a more specific naming convention.
  default     = "my-opentofu-cloudfront-static-assets-2025-demo"
}

variable "ssh_allowed_cidrs" {
  description = "List of CIDR blocks allowed to SSH into the EC2 instance."
  type        = list(string)
  default     = ["0.0.0.0/0"] # A sensible default for initial setup, but restrict for production!
}

variable "ssh_public_key" {
  description = "The SSH public key content to assign to the EC2 instance."
  type        = string
  sensitive   = true // Mark as sensitive so it's not shown in logs
}

variable "environment" {
  description = "The deployment environment (e.g., dev, staging, prod)."
  type        = string
  default     = "dev"
}