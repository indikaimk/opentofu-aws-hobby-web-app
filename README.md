## A hobby web app on AWS with OpenTofu

This OpenTofu configuration provisions AWS infrastructure, for running a hobby web app on a tight budget. It consists mainly of one EC2 instance, AWS Cloud Front distribution and an S3 bucket. 


What make this setup suitable only for a hobby web app and not an enterprise application? And how do we meet the **tight budget**?

You can read more about it [here](https://cloudqubes.com/letters/how-to-deploy-a-web-application-in-aws-on-a-tight-budget).


## 🚀 Project Overview
This project sets up the following AWS resources:

VPC: A dedicated virtual network for your resources.

Public Subnet & Internet Gateway: Allows resources in the public subnet to communicate with the internet.

EC2 Instance: A Linux virtual server configured with Apache, designed to serve a web application.

EBS Volumes: Two additional Elastic Block Store volumes (8GB and 12GB) attached, formatted, and mounted to the EC2 instance.

Elastic IP (EIP): A static public IP address assigned to the EC2 instance for consistent access.

S3 Bucket (Static Assets): An S3 bucket for hosting static content.

CloudFront Distribution: A Content Delivery Network (CDN) that fronts both the S3 bucket (for static assets) and the EC2 instance (for dynamic content). It uses path-based routing (/app/* for EC2, /* for S3).

IAM Role & Policy: Grants the EC2 instance permission to write to the static assets S3 bucket.

SSH Key Pair: Manages an SSH key pair for secure access to the EC2 instance.

Remote State Management: Configures OpenTofu to store its state file in a versioned and encrypted S3 bucket, utilizing S3 Object Locking for state locking.

## 📋 Prerequisites
Before you begin, ensure you have the following:

AWS Account: An active AWS account with appropriate IAM permissions to create the resources listed above.

AWS CLI: Configured with credentials that have programmatic access to your AWS account.

OpenTofu CLI: Installed on your local machine.

SSH Key Pair: A locally generated SSH key pair. You'll need the public key content for the ssh_public_key variable. If you don't have one, generate it using ssh-keygen -t rsa -b 4096 -f ~/.ssh/my-ec2-key.

Globally Unique Names: You'll need to provide unique names for your S3 buckets and DynamoDB table (if used for state locking).

## 📁 File Structure

my-opentofu-project/
├── main.tf             # Defines the main AWS resources (VPC, EC2, S3, CloudFront, IAM, EBS)
├── variables.tf        # Declares input variables for customization
├── providers.tf        # Configures the AWS provider and remote state backend
├── outputs.tf          # Defines output values to display after deployment
├── terraform.tfvars    # (Optional) Default variable values for your deployment
├── dev.tfvars          # Example variable values for a development environment
├── prod.tfvars         # Example variable values for a production environment
└── .gitignore          # Specifies files to ignore in Git (e.g., state files, private keys)

## ⚙️ Setup & Deployment
Clone the Repository:

```bash
git clone https://github.com/indikaimk/opentofu-aws-hobby-web-app
cd my-opentofu-project
```

Prepare your tfvars file:
Create a terraform.tfvars file (or dev.tfvars/prod.tfvars if managing environments) in the project root.
Important:

Replace `cloudqubes-hobby-web-app` in s3_bucket_name with a globally unique name.

Replace `cloudqubes-opentofu` in providers.tf and the aws_s3_bucket.opentofu_state_bucket resource with a globally unique name for your OpenTofu state bucket.

Paste your SSH public key content into the ssh_public_key variable.

Adjust ssh_allowed_cidrs to your ISP's public IP CIDR for SSH access (e.g., ["203.0.113.0/32"]).

Example terraform.tfvars:

aws_region           = "us-east-1"
project_name         = "my-web-app"
vpc_cidr_block       = "10.0.0.0/16"
public_subnet_cidr_block = "10.0.1.0/24"
ami_id               = "ami-053b0d53c279acc90" # Verify for your region
instance_type        = "t2.micro"
s3_bucket_name       = "my-unique-static-assets-2025-prod"
ssh_public_key       = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQDc... your_key_comment"
ssh_allowed_cidrs    = ["YOUR_PUBLIC_IP_CIDR_HERE"] # e.g., ["203.0.113.0/32"]

**A note about ssh_allowed_cidrs**:
Read the [Security groups](https://cloudqubes.com/letters/how-to-deploy-a-web-application-in-aws-on-a-tight-budget) in this post to understand why we use this and how to set the values.

Initialize OpenTofu:
This command downloads the necessary providers and sets up the S3 backend for remote state.

```bash
tofu init -reconfigure
```

If you're migrating from a local state or changing backend configurations, OpenTofu will prompt you to migrate. Confirm by typing yes.

Review the Plan:
Always review the execution plan before applying changes.

```shell
tofu plan
# Or for a specific environment:
# tofu plan -var-file="dev.tfvars"
```

Apply the Configuration:
If the plan looks good, apply the changes to provision your infrastructure.

```shell
tofu apply
# Or for a specific environment:
# tofu apply -var-file="prod.tfvars"
```

Confirm the action by typing yes when prompted.

🌐 Accessing Resources
After a successful tofu apply, you can get the key access points from the outputs:

EC2 Public IP:

```shell
tofu output ec2_public_ip
```

CloudFront Main Domain (for S3 static assets):

```shell
tofu output cloudfront_domain_name
```

You can access your static index.html at https://<cloudfront_domain_name>/index.html.

CloudFront EC2 App URL:

```shell
tofu output ec2_cloudfront_url
```

This will point to the /app/index.html on your EC2 instance via CloudFront.

SSH into EC2 Instance:
Use the private key you generated locally:

```shell
chmod 400 ~/.ssh/my-ec2-key # Ensure correct permissions
ssh -i ~/.ssh/my-ec2-key ec2-user@$(tofu output ec2_public_ip)
```

(Replace ec2-user with the appropriate username for your AMI if it's not Amazon Linux).

🧹 Cleanup
To destroy all the resources provisioned by this OpenTofu configuration (except for the S3 bucket, EBS volumes, and CloudFront distribution, which are protected by lifecycle rules and retain_on_delete):

```shell
tofu destroy
# Or for a specific environment:
# tofu destroy -var-file="dev.tfvars"
```

Confirm the action by typing yes when prompted.

## Important Note on Protected Resources
The S3 bucket (aws_s3_bucket.static_assets), EBS volumes (aws_ebs_volume.web_server_volume_1, aws_ebs_volume.web_server_volume_2), and CloudFront distribution (aws_cloudfront_distribution.s3_distribution) are configured with lifecycle { prevent_destroy = true } or retain_on_delete = true. This means tofu destroy will not delete them. You will need to manually remove these protections from the OpenTofu code and run tofu apply again, then tofu destroy to remove them. For the S3 bucket, you might also need to manually empty it before it can be deleted.

## ⚠️ Security Considerations
SSH Access: The ssh_allowed_cidrs variable defaults to 0.0.0.0/0 for ease of setup. For production environments, always restrict this to specific IP addresses or use AWS Systems Manager Session Manager for more secure access.

S3 Bucket Names: Ensure all S3 bucket names are globally unique to avoid deployment failures.

IAM Permissions: The IAM role assigned to the EC2 instance has specific S3 write permissions. Follow the principle of least privilege.

CloudFront to EC2 HTTPS: For a production setup, consider configuring your EC2 instance (or an ALB in front of it) to serve HTTPS and update the CloudFront custom origin to use https-only for end-to-end encryption.

EIPs: Elastic IPs incur a small charge when not associated with a running instance. Remember to release them if no longer needed.