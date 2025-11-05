// This file contains the core infrastructure definitions.

// -----------------------------------------------------------------------------
// VPC (Virtual Private Cloud) Configuration
// -----------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr_block // Defines the IP address range for the VPC
  enable_dns_hostnames = false               // Enables DNS hostnames for instances in the VPC
  enable_dns_support   = false               // Enables DNS resolution for the VPC

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

// Public Subnet within the VPC
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id // Associates the subnet with the main VPC
  cidr_block              = var.public_subnet_cidr_block
  map_public_ip_on_launch = true // Automatically assigns public IP to instances launched in this subnet
  availability_zone       = "${var.aws_region}a" // Specifies an availability zone

  tags = {
    Name = "${var.project_name}-public-subnet"
  }
}

// Internet Gateway for the VPC (allows communication with the internet)
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id // Attaches the internet gateway to the VPC

  tags = {
    Name = "${var.project_name}-igw"
  }
}

// Route Table for the public subnet (directs traffic to the internet gateway)
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"             // Directs all outbound traffic
    gateway_id = aws_internet_gateway.main.id // To the internet gateway
  }

  tags = {
    Name = "${var.project_name}-public-route-table"
  }
}

// Association between the public subnet and the route table
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

// -----------------------------------------------------------------------------
// EC2 Instance Configuration
// -----------------------------------------------------------------------------
// Security Group for the EC2 instance (defines inbound/outbound rules)
resource "aws_security_group" "ec2_sg" {
  vpc_id      = aws_vpc.main.id
  name        = "${var.project_name}-ec2-sg"
  description = "Allow SSH and HTTP traffic"

  // Inbound rule for SSH (port 22)
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.ssh_allowed_cidrs // Allows SSH from a your ISP's public IP subnet
  }

  // Inbound rule for HTTP (port 80)
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    prefix_list_ids = data.aws_prefix_list.cloudfront_origin_facing.cidr_blocks # Only allow traffic from CloudFront origin-facing IPs
  }

  // Outbound rule (allows all outbound traffic)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1" // -1 means all protocols
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-ec2-sg"
  }
}

// IAM Role for EC2 to assume
resource "aws_iam_role" "ec2_s3_writer_role" {
  name = "${var.project_name}-ec2-s3-writer-role"

  // Defines who can assume this role (in this case, EC2 instances)
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      },
    ]
  })

  tags = {
    Name = "${var.project_name}-ec2-s3-writer-role"
  }
}

// IAM Policy to allow S3 write access
resource "aws_iam_policy" "s3_writer_policy" {
  name        = "${var.project_name}-s3-writer-policy"
  description = "Allows EC2 instance to write to the designated S3 bucket"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:DeleteObject",
          "s3:ListBucket", // Often needed for certain operations like listing contents before writing
        ]
        Resource = [
          aws_s3_bucket.static_assets.arn,        // For ListBucket on the bucket itself
          "${aws_s3_bucket.static_assets.arn}/*", // For object-level operations
        ]
      },
    ]
  })
}

// Attach the S3 write policy to the EC2 IAM role
resource "aws_iam_role_policy_attachment" "ec2_s3_writer_policy_attach" {
  role       = aws_iam_role.ec2_s3_writer_role.name
  policy_arn = aws_iam_policy.s3_writer_policy.arn
}

// IAM Instance Profile to attach the role to the EC2 instance
resource "aws_iam_instance_profile" "ec2_s3_writer_profile" {
  name = "${var.project_name}-ec2-s3-writer-profile"
  role = aws_iam_role.ec2_s3_writer_role.name

  tags = {
    Name = "${var.project_name}-ec2-s3-writer-profile"
  }
}

// EBS Volume 1 (8GB)
resource "aws_ebs_volume" "web_server_volume_1" {
  availability_zone = aws_subnet.public.availability_zone
  size              = 8 // 8 GB
  type              = "gp2" # General Purpose SSD

  tags = {
    Name = "${var.project_name}-web-server-volume-1"
  }

  # lifecycle {
  #   prevent_destroy = true # Prevent accidental deletion of this volume
  # }
}

// EBS Volume 2 (12GB)
resource "aws_ebs_volume" "web_server_volume_2" {
  availability_zone = aws_subnet.public.availability_zone
  size              = 12 // 12 GB
  type              = "gp2" # General Purpose SSD

  tags = {
    Name = "${var.project_name}-web-server-volume-2"
  }

  # lifecycle {
  #   prevent_destroy = true # Prevent accidental deletion of this volume
  # }
}

// SSH Key Pair for EC2 access
resource "aws_key_pair" "ec2_ssh_key" {
  key_name   = "${var.project_name}-ssh-key"
  public_key = var.ssh_public_key // Public key content from variables.tf
}

// Elastic IP (EIP) for the EC2 instance
resource "aws_eip" "web_server_eip" {
  domain = "vpc"
  tags = {
    Name = "${var.project_name}-web-server-eip"
  }
}

// Association between the Elastic IP and the EC2 instance
resource "aws_eip_association" "web_server_eip_assoc" {
  instance_id   = aws_instance.web_server.id
  allocation_id = aws_eip.web_server_eip.id
}

# data "aws_prefix_list" "cloudfront_origin_facing" {
#   prefix_list_id = aws_vpc_endpoint.private_s3.prefix_list_id.prefix_list_id
#   # name = "com.amazonaws.global.cloudfront.origin-facing"
# }


resource "aws_vpc_endpoint" "cloudfront" {
  vpc_id       = aws_vpc.main.id
  service_name = "com.amazonaws.global.cloudfront"
}

data "aws_prefix_list" "cloudfront_origin_facing" {
  prefix_list_id = aws_vpc_endpoint.cloudfront.prefix_list_id
}

// EC2 Instance
resource "aws_instance" "web_server" {
  ami                         = var.ami_id                 // Amazon Machine Image ID
  instance_type               = var.instance_type          // Instance size (e.g., t2.micro)
  subnet_id                   = aws_subnet.public.id       // Launches instance in the public subnet
  vpc_security_group_ids      = [aws_security_group.ec2_sg.id] // Attaches the security group
  iam_instance_profile        = aws_iam_instance_profile.ec2_s3_writer_profile.name // Attach the IAM role
  key_name                    = aws_key_pair.ec2_ssh_key.key_name // Assign the SSH key pair to the instance

  tags = {
    Name = "${var.project_name}-web-server"
  }
}

// Attach EBS Volume 1 to the EC2 instance
resource "aws_volume_attachment" "web_server_volume_1_attachment" {
  device_name = "/dev/sdh" # Common device name for attached volumes
  volume_id   = aws_ebs_volume.web_server_volume_1.id
  instance_id = aws_instance.web_server.id
}

// Attach EBS Volume 2 to the EC2 instance
resource "aws_volume_attachment" "web_server_volume_2_attachment" {
  device_name = "/dev/sdi" # Common device name for attached volumes
  volume_id   = aws_ebs_volume.web_server_volume_2.id
  instance_id = aws_instance.web_server.id
}


// -----------------------------------------------------------------------------
// S3 Bucket Configuration
// -----------------------------------------------------------------------------
resource "aws_s3_bucket" "static_assets" {
  bucket = var.s3_bucket_name // Unique bucket name

  tags = {
    Name = "${var.project_name}-static-assets"
  }

  // Prevent accidental deletion of the S3 bucket
  force_destroy = false # Set to true to allow deletion of non-empty buckets
  # lifecycle {
  #   prevent_destroy = true # Prevent OpenTofu from destroying this bucket
  # }
}

// S3 Bucket Public Access Block (to prevent accidental public access)
resource "aws_s3_bucket_public_access_block" "static_assets" {
  bucket = aws_s3_bucket.static_assets.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

// -----------------------------------------------------------------------------
// CloudFront Distribution Configuration
// -----------------------------------------------------------------------------
// CloudFront Origin Access Identity (OAI)
// This allows CloudFront to access your S3 bucket without making it publicly readable.
resource "aws_cloudfront_origin_access_identity" "s3_oai" {
  comment = "OAI for ${aws_s3_bucket.static_assets.id}"
}

// S3 Bucket Policy to allow CloudFront OAI access
resource "aws_s3_bucket_policy" "s3_access_policy" {
  bucket = aws_s3_bucket.static_assets.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = {
          AWS = aws_cloudfront_origin_access_identity.s3_oai.iam_arn
        }
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.static_assets.arn}/*"
      },
      {
        Effect    = "Allow"
        Principal = {
          Service = "cloudfront.amazonaws.com"
        }
        Action    = "s3:ListBucket"
        Resource  = aws_s3_bucket.static_assets.arn
        Condition = {
          StringEquals = {
            "aws:SourceArn" = aws_cloudfront_distribution.s3_distribution.arn
          }
        }
      }
    ]
  })
}


// CloudFront Distribution
resource "aws_cloudfront_distribution" "s3_distribution" {
  // Prevent accidental deletion of the CloudFront distribution
  retain_on_delete = true

  // S3 Origin for static assets
  origin {
    domain_name = aws_s3_bucket.static_assets.bucket_regional_domain_name
    origin_id   = "S3-${aws_s3_bucket.static_assets.id}"

    s3_origin_config {
      origin_access_identity = aws_cloudfront_origin_access_identity.s3_oai.cloudfront_access_identity_path
    }
  }

  // EC2 Instance as a Custom Origin for dynamic content/app
  origin {
    domain_name = aws_instance.web_server.public_dns // Use public DNS of EC2
    origin_id   = "EC2-web-server"
    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only" // EC2 is serving HTTP, CloudFront handles HTTPS to viewer
      origin_ssl_protocols   = ["TLSv1.2"] // Ensure secure communication from CloudFront to origin
    }
  }

  enabled             = true
  is_ipv6_enabled     = true
  comment             = "CloudFront distribution for S3 static assets and EC2 web app"
  default_root_object = "index.html" // Default file to serve if no specific path is requested

  // Cache Behavior for EC2 web app (e.g., /app/*) - This must be *before* the default behavior
  ordered_cache_behavior {
    path_pattern     = "/app/*" // Requests starting with /app/ will go to EC2
    target_origin_id = "EC2-web-server"

    allowed_methods = ["GET", "HEAD", "OPTIONS"] // Allow common web app methods
    cached_methods  = ["GET", "HEAD"]            // Cache GET/HEAD requests

    forwarded_values {
      query_string = true // Forward query strings to EC2 for dynamic requests
      headers = ["Host", "User-Agent"] // Forward useful headers
      cookies {
        forward = "all" // Forward cookies to EC2 for session management
      }
    }

    viewer_protocol_policy = "redirect-to-https" // Redirect HTTP to HTTPS for viewers
    min_ttl                = 0
    default_ttl            = 0 // Do not cache by default for dynamic content
    max_ttl                = 0
  }


  // Default Cache Behavior (for S3 static assets)
  default_cache_behavior {
    allowed_methods  = ["GET", "HEAD"]
    cached_methods   = ["GET", "HEAD"]
    target_origin_id = "S3-${aws_s3_bucket.static_assets.id}" // Points to S3

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    viewer_protocol_policy = "redirect-to-https" // Redirects HTTP to HTTPS
    min_ttl                = 0
    default_ttl            = 3600 // Cache static assets for 1 hour
    max_ttl                = 86400 // Max cache for 24 hours
  }

  // Restrictions for the distribution (e.g., allow all countries)
  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  // Viewer certificate (uses default CloudFront certificate for HTTPS)
  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = {
    Name = "${var.project_name}-cloudfront-distribution"
  }
}




