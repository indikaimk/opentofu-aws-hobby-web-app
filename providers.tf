// Defines the AWS provider and its required version.
terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  // Backend configuration for remote state
  // This specifies where OpenTofu will store its state file.
  // Using S3 for state management is a common and robust practice.
  backend "s3" {
    bucket         = "cloudqubes-opentofu" // IMPORTANT: This MUST be globally unique!
    key            = "my-web-app/aws-infrastructure.tfstate"       // Path to the state file within the bucket
    region         = "us-east-2"                            // Must match your provider region
    encrypt        = true                                   // Encrypts the state file at rest
  }
}

provider "aws" {
  region = var.aws_region // Uses the region defined in variables.tf
}

# 
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}