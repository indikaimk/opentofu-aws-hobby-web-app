# terraform.tfvars

# AWS Region to deploy resources into
aws_region = "us-east-2"

# A unique name for your project, used for resource tagging.
project_name = "my-web-app-prod"

# The CIDR block for the VPC.
vpc_cidr_block = "10.10.0.0/16"

# The CIDR block for the public subnet.
public_subnet_cidr_block = "10.10.1.0/24"

# The AMI ID for the EC2 instance. (Ubuntu 24.04 LTS in us-east-2, ARM-64 CPU)
# If you change the `aws_region` above, you MUST update this AMI ID to one valid for that region.
ami_id = "ami-0c96d7d095577f8de"

# The instance type for the EC2 instance.
instance_type = "t4g.micro"

# A globally unique name for the S3 bucket for static assets.
# This MUST be globally unique across ALL AWS S3 buckets.
s3_bucket_name = "cloudqubes-web-app-prod"

# Public IP subnets to allow SSH access from.
ssh_allowed_cidrs = ["111.223.0.0/16"]

# The SSH public key content to assign to the EC2 instance.
ssh_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC3..."