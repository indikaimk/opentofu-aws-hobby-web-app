## A hobby web app setup on AWS with OpenTofu

This OpenTofu configuration provisions an EC2 instance, S3 bucket, CloudFront distribution with other supportive AWS resources for running a hobby web app on a tight budget.

[Read more](https://cloudqubes.com/letters/how-to-deploy-a-web-application-in-aws-on-a-tight-budget) on how do we make the **tight budget** possible?


## 🚀 Project Overview
This project sets up the following AWS resources:

VPC: A dedicated virtual network for your resources.

Egress only Internet Gateway: Allows the EC2 instance to communicate with the internet for downloading code and patches.

EC2 Instance: An ARM CPU powered Linux virtual server, designed to serve a web application.

EBS Volumes: Two additional Elastic Block Store volumes mounted to the EC2 instance.

S3 Bucket: For hosting static content.

CloudFront Distribution: A Content Delivery Network (CDN) that fronts both the S3 bucket (for static assets) and the EC2 instance (for dynamic content). It uses path-based routing (/app/* for EC2, /* for S3).

IAM Role & Policy: Grants the EC2 instance permission to write to the static assets S3 bucket.

EC2 Instance Connection Endpoint: Allow SSH into the EC2 instance.

Security groups: Two security groups for the EC2 instance and the EC2 Instance Connection Endpoint.

Remote State Management: Configures OpenTofu to store its state file in a versioned and encrypted S3 bucket, utilizing S3 Object Locking for state locking.

## 📋 Prerequisites
Before you begin, ensure you have the following:

AWS Account: An active AWS account with appropriate IAM permissions to create the resources listed above.

AWS CLI: Configured with credentials that have programmatic access to your AWS account.

OpenTofu CLI: Installed on your local machine.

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


Example terraform.tfvars:

aws_region           = "us-east-1"
project_name         = "my-web-app"
vpc_cidr_block       = "10.0.0.0/16"
public_subnet_cidr_block = "10.0.1.0/24"
ami_id               = "ami-053b0d53c279acc90" # Verify for your region
instance_type        = "t2.micro"
s3_bucket_name       = "my-unique-static-assets-2025-prod"

Initialize OpenTofu:
This command downloads the necessary providers and sets up the S3 backend for remote state.

```bash
tofu init -reconfigure
```

If you're migrating from a local state or changing backend configurations, OpenTofu will prompt you to migrate. Confirm by typing yes.

Review the Plan:
Always review the execution plan before applying changes.

```shell
tofu plan -out=plans/.dev --var-file=dev.tfvars  
```

Apply the Configuration:
If the plan looks good, apply the changes to provision your infrastructure.

```shell
tofu apply plans/.dev
```


🌐 Accessing Resources
After a successful tofu apply, you can get the key access points from the outputs:

CloudFront Main Domain (for S3 static assets):

```shell
tofu output cloudfront_domain_name
```


🧹 Cleanup
To destroy all the resources provisioned by this OpenTofu configuration:

```shell
tofu plan -out=plans/.dev-destroy --var-file=dev.tfvars -destroy
tofu apply "plans/.dev-destroy"
```

Confirm the action by typing yes when prompted.

## Important Note Protecting Resources

When destroying, this OpenTofu configuration deletes the S3 bucket and EBS volumes as well. This is not the desired behavior in production as it could loose important data.

So, use protection mechanisms to prevent deletion of such resources.

Here's how to prevent deletion of EBS volumes:
```hcl
resource "aws_ebs_volume" "web_server_volume_1" {
  availability_zone = aws_subnet.private.availability_zone
  size              = 10
  type              = "gp3" # General Purpose SSD

  tags = {
    Name = "${var.project_name}-web-server-volume-1"
  }

   lifecycle {
     prevent_destroy = true
   }
}
```

For S3 buckets, you can use `force_destroy = false` which prevent bucket deletion, if there are objects in the bucket.

```hcl
resource "aws_s3_bucket" "static_assets" {
  bucket = var.s3_bucket_name // Unique bucket name

  tags = {
    Name = "${var.project_name}-static-assets"
  }

  // Prevent accidental deletion of the S3 bucket
  force_destroy = false # Set to true to allow deletion of non-empty buckets

}
```

## ⚠️ Security Considerations


IAM Permissions: The IAM role assigned to the EC2 instance has specific S3 write permissions. Follow the principle of least privilege.

CloudFront to EC2 HTTPS: For a production setup, consider configuring your EC2 instance (or an ALB in front of it) to serve HTTPS and update the CloudFront custom origin to use https-only for end-to-end encryption.
