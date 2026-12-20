## AWS Terraform Modules

A modular collection of production-ready, reusable AWS Terraform modules located in the `components/` directory.

### Contents

- [Provider Configuration](#provider-configuration)
- [Available Modules & Sample Usages](#available-modules--sample-usages)
  - [1. Networking & VPC](#1-networking--vpc) (`components/vpc`)
    - [fck-nat NAT Instance](#fck-nat-nat-instance) (`components/fck_nat`)
  - [2. Storage & Security](#2-storage--security)
    - [S3 Bucket](#s3-bucket) (`components/s3_buckets`)
    - [AWS KMS Key](#aws-kms-key) (`components/kms`)
    - [AWS Secrets Manager](#aws-secrets-manager) (`components/secret_manager`)
  - [3. Compute & Auto-Scaling](#3-compute--auto-scaling)
    - [EC2 Instance](#ec2-instance) (`components/ec2_instance`)
    - [Application Load Balancer (ALB)](#application-load-balancer-alb) (`components/alb`)
    - [Auto Scaling Group (ASG)](#auto-scaling-group-asg) (`components/asg`)
  - [4. Database](#4-database)
    - [Relational Database Service (RDS)](#relational-database-service-rds) (`components/rds`)
  - [5. Containers & Serverless](#5-containers--serverless)
    - [AWS Lambda Function](#aws-lambda-function) (`components/lambda_functions`)
    - [Amazon ECR (Elastic Container Registry)](#amazon-ecr-elastic-container-registry) (`components/ecr`)
    - [Amazon EKS (Elastic Kubernetes Service)](#amazon-eks-elastic-kubernetes-service) (`components/eks`)
  - [6. Edge & Web Services](#6-edge--web-services)
    - [Amazon API Gateway (HTTP API)](#amazon-api-gateway-http-api) (`components/api_gateway`)
    - [Amazon CloudFront Distribution](#amazon-cloudfront-distribution) (`components/cloudfront`)
    - [Amazon Route 53 DNS Record](#amazon-route-53-dns-record) (`components/route53`)
    - [AWS Amplify](#aws-amplify) (`components/amplify`)
  - [7. Messaging & Event-Driven Architecture](#7-messaging--event-driven-architecture)
    - [Amazon SQS (Simple Queue Service)](#amazon-sqs-simple-queue-service) (`components/sqs`)
    - [Amazon SNS (Simple Notification Service)](#amazon-sns-simple-notification-service) (`components/sns`)
    - [Amazon EventBridge](#amazon-eventbridge) (`components/eventbridge`)
  - [8. Identity & Access Management (IAM)](#8-identity--access-management-iam)
    - [IAM Users](#iam-users) (`components/iam_user`)
    - [IAM Custom Policy](#iam-custom-policy) (`components/iam_policy`)
    - [IAM Group](#iam-group) (`components/iam_group`)
    - [IAM Role](#iam-role) (`components/iam_role`)
    - [GitHub Actions OIDC Provider & Role](#github-actions-oidc-provider--role) (`components/iam_oidc`)
  - [9. Monitoring & Observability](#9-monitoring--observability)
    - [Amazon CloudWatch](#amazon-cloudwatch) (`components/cloudwatch`)
- [Complete End-to-End Architecture Example](#complete-end-to-end-architecture-example)
- [Standard Terraform Workflow](#standard-terraform-workflow)

---

### Provider Configuration

Create a `provider.tf` file in your root directory:

```hcl
terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = ">= 4.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}
```

---

## Available Modules & Sample Usages

> [!TIP]
> **GitHub Remote Sources**: All module examples below reference this repository directly using Terraform's GitHub source format with the double-slash (`//`) subdirectory syntax:
> ```hcl
> source = "github.com/Ajaytekam/aws_terraform_modules//components/<module_name>?ref=main"
> ```
> - For **private repositories** using SSH: `source = "git::git@github.com:Ajaytekam/aws_terraform_modules.git//components/<module_name>?ref=main"`
> - For **local development**: replace the GitHub URL with the local path: `source = "./components/<module_name>"`
> - For **production releases**: replace `?ref=main` with a Git release tag (e.g., `?ref=v1.0.0`).

---

### 1. Networking & VPC
- **Module:** `components/vpc` ([Module Documentation](./components/vpc/README.md))
- **Description:** Deploys a VPC with configurable public & private subnets (defaults to 2 public and 1 private subnet), Internet Gateway, optional NAT Gateway (`enable_nat_gateway = true`), NACLs, and baseline Security Groups.

```hcl
module "vpc" {
  source               = "github.com/Ajaytekam/aws_terraform_modules//components/vpc?ref=main"
  name                 = "app-network"
  vpc_cidr             = "10.0.0.0/16"
  # public_subnet_count  = 2     # Default: 2 (configurable 0-8)
  # private_subnet_count = 1     # Default: 1 (configurable 0-8; use >= 2 for RDS/EKS)
  # enable_nat_gateway   = true  # Set to true only when private subnets require outbound internet access

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

#### fck-nat NAT Instance
- **Module:** `components/fck_nat` ([Module Documentation](./components/fck_nat/README.md))
- **Description:** Low-cost `fck-nat` EC2 NAT instance (`t4g.nano` by default) deployed in a public subnet with `source_dest_check = false`, Elastic IP, scoped private subnet security group, optional SSM role, and private route table `0.0.0.0/0` wiring.

```hcl
module "fck_nat" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/fck_nat?ref=main"
  name                    = "app-fck-nat"
  vpc_id                  = module.vpc.vpc_id
  public_subnet_id        = module.vpc.public_subnet_ids[0]
  private_subnet_ids      = module.vpc.private_subnet_ids
  private_route_table_ids = [module.vpc.private_route_table_id]

  tags = {
    Environment = "dev"
  }
}
```

---

### 2. Storage & Security

#### S3 Bucket
- **Module:** `components/s3_buckets`
- **Description:** Encrypted, versioned S3 bucket with all public access blocked by default.

```hcl
module "s3_bucket" {
  source        = "github.com/Ajaytekam/aws_terraform_modules//components/s3_buckets?ref=main"
  bucket_name   = "my-unique-app-data-bucket-2026"
  versioning    = true
  force_destroy = false

  tags = {
    Environment = "dev"
  }
}
```

#### AWS KMS Key
- **Module:** `components/kms`
- **Description:** Customer managed KMS key with automatic rotation and key alias.

```hcl
module "kms" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/kms?ref=main"
  alias_name              = "app-data-key"
  description             = "Customer managed KMS key for data encryption"
  deletion_window_in_days = 30

  tags = {
    Environment = "dev"
  }
}
```

#### AWS Secrets Manager
- **Module:** `components/secret_manager`
- **Description:** Securely store database credentials or API tokens.

```hcl
module "db_secret" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/secret_manager?ref=main"
  secret_name             = "app/database/credentials"
  description             = "Database admin credentials"
  secret_value            = "StrongPassword123!"
  recovery_window_in_days = 0

  tags = {
    Environment = "dev"
  }
}
```

---

### 3. Compute & Auto-Scaling

#### EC2 Instance
- **Module:** `components/ec2_instance`
- **Description:** Single EC2 instance with encrypted EBS root volume, optional auto-generated or custom SSH key pair, dynamic AMI resolution (**x86_64 / amd64** and **arm64 Graviton**), startup initialization script from file or inline commands (`user_data_file`, `start_script_file`, or `user_data`), and conditional Port 22 rules for **both Security Group and Network ACL (NACL)** when `enable_public_ssh = true`.

**Option A: Auto-generate a private key pair with SSH & Init Script**
```hcl
module "ec2" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name                    = "app-server"
  vpc_id                  = module.vpc.vpc_id
  subnet_id               = module.vpc.public_subnet_ids[0]
  # architecture          = "x86_64"                # Optional: "x86_64" (amd64) or "arm64" (defaults to "x86_64")
  # instance_type         = "t3.micro"              # Optional: defaults to t3.micro for x86_64, t4g.micro for arm64
  # ami_id                = "ami-xxxxxx"            # Optional: dynamically fetched if omitted
  volume_size             = 20
  create_key_pair         = true                    # Generates a new 4096-bit RSA key pair
  enable_public_ssh       = true                    # Opens port 22 in BOTH Security Group & Subnet NACL
  ssh_allowed_cidr_blocks = ["0.0.0.0/0"]           # Or restrict to your IP: ["x.x.x.x/32"]

  # Optional initialization / startup script
  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf install -y docker git
    systemctl enable --now docker
    usermod -aG docker ec2-user
  EOF

  tags = {
    Environment = "dev"
  }
}

# Output the private key and public IP to connect
output "ec2_private_key" {
  value     = module.ec2.private_key_pem
  sensitive = true
}

output "ec2_public_ip" {
  value = module.ec2.public_ip
}
```

**Option B: ARM64 Graviton Instance (`arm64`)**
```hcl
module "ec2_arm" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name                    = "app-server-arm"
  vpc_id                  = module.vpc.vpc_id
  subnet_id               = module.vpc.public_subnet_ids[0]
  architecture            = "arm64"                 # Automatically fetches latest Amazon Linux 2023 ARM64 AMI
  instance_type           = "t4g.micro"             # Defaults to t4g.micro for arm64
  create_key_pair         = true
  enable_public_ssh       = true                    # Opens port 22 in BOTH Security Group & Subnet NACL
  ssh_allowed_cidr_blocks = ["0.0.0.0/0"]
}
```

> **How to SSH into your instance using the generated key:**
> ```bash
> # 1. Extract and save the private key
> terraform output -raw ec2_private_key > ec2-key.pem
> chmod 400 ec2-key.pem
>
> # 2. Connect via SSH
> ssh -i ec2-key.pem ec2-user@<ec2_public_ip>
> ```

**Option C: AWS Systems Manager (SSM) in Public Subnet (No Port 22 Open)**
```hcl
module "ec2_ssm_public" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name              = "app-server-ssm"
  vpc_id            = module.vpc.vpc_id
  subnet_id         = module.vpc.public_subnet_ids[0]
  enable_ssm_public = true # Automatically provisions IAM role with AmazonSSMManagedInstanceCore & public IP

  # No open Port 22 required in Security Group or NACL!
}
```

> **Connect via AWS CLI or AWS Console:**
> ```bash
> aws ssm start-session --target <instance_id>
> ```

**Option D: AWS Systems Manager (SSM) in Private Subnet (Zero Internet / No NAT Gateway Needed)**
```hcl
module "ec2_ssm_private" {
  source               = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name                 = "app-server-private"
  vpc_id               = module.vpc.vpc_id
  subnet_id            = module.vpc.private_subnet_ids[0]
  private_subnet_ids   = module.vpc.private_subnet_ids
  enable_ssm_private   = true # Provisions IAM role + 3 required SSM VPC Endpoints (ssm, ssmmessages, ec2messages)

  # Completely private and isolated, no public IP, no NAT gateway needed!
}
```

**Option E: Use an existing AWS Key Pair or local public key**
```hcl
module "ec2" {
  source    = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name      = "app-server"
  vpc_id    = module.vpc.vpc_id
  subnet_id = module.vpc.public_subnet_ids[0]
  # ami_id  = "ami-xxxxxx"

  # Choice 1: Existing key name already in AWS
  key_name  = "my-existing-aws-key"

  # Choice 2: Or import from local public key file
  # public_key = file("~/.ssh/id_rsa.pub")

  tags = {
    Environment = "dev"
  }
}
```

**Option F: Bootstrap using a Start Script File (`user_data_file` or `start_script_file`)**
```hcl
module "ec2" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name                    = "app-server"
  vpc_id                  = module.vpc.vpc_id
  subnet_id               = module.vpc.public_subnet_ids[0]
  enable_public_ssh       = true
  create_key_pair         = true

  # Choice 1: Plain start script file
  user_data_file          = "${path.module}/scripts/start.sh" # Or alias: start_script_file

  # Choice 2: Templated start script with variables (rendered via templatefile)
  # user_data_file        = "${path.module}/scripts/start.sh.tpl"
  # user_data_vars        = {
  #   app_port = 8080
  #   env      = "production"
  # }

  # Optional: Recreate instance whenever the user_data script changes
  # user_data_replace_on_change = true

  tags = {
    Environment = "prod"
  }
}
```

**Option G: Custom Security Group Ingress & Egress Rules**
```hcl
module "ec2_web" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name              = "web-server"
  vpc_id            = module.vpc.vpc_id
  subnet_id         = module.vpc.public_subnet_ids[0]
  enable_public_ssh = true

  # Custom inbound rules (added alongside SSH if enable_public_ssh = true)
  ingress_rules = [
    {
      description = "Allow HTTP"
      from_port   = 80
      to_port     = 80
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    },
    {
      description = "Allow HTTPS"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]

  # Optional custom outbound rules (replaces default 0.0.0.0/0 allow-all unless allow_all_egress = true)
  egress_rules = [
    {
      description = "Allow outbound HTTPS"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]

  # Optional: keep default allow-all outbound rule in addition to custom egress_rules
  # allow_all_egress = true

  # Optional: attach existing security groups as well
  # additional_security_group_ids = [module.vpc.baseline_security_group_id]

  tags = {
    Environment = "prod"
  }
}
```

**Option H: Assign Custom IAM Role (Existing Role or Module-Created Role)**
```hcl
# Choice 1: Assign an existing IAM role by name (auto-wraps in an Instance Profile)
module "ec2_existing_role" {
  source        = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name          = "app-server"
  vpc_id        = module.vpc.vpc_id
  subnet_id     = module.vpc.private_subnet_ids[0]
  iam_role_name = module.ec2_app_role.role_name
}

# Choice 2: Create a custom IAM role directly with managed/inline policies
module "ec2_custom_role" {
  source               = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name                 = "app-server"
  vpc_id               = module.vpc.vpc_id
  subnet_id            = module.vpc.public_subnet_ids[0]
  enable_ssm_public    = true
  custom_iam_role_name = "app-server-ec2-role"
  iam_role_policy_arns = ["arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"]
  iam_role_policy_json = data.aws_iam_policy_document.custom_permissions.json
}
```

#### Application Load Balancer (ALB)
- **Module:** `components/alb`
- **Description:** Public/internal ALB, HTTP/HTTPS listener, target group, and ingress security group.

```hcl
module "alb" {
  source              = "github.com/Ajaytekam/aws_terraform_modules//components/alb?ref=main"
  name                = "web-alb"
  vpc_id              = module.vpc.vpc_id
  public_subnet_ids   = module.vpc.public_subnet_ids
  internal            = false
  target_port         = 80
  health_check_path   = "/"
  allowed_cidr_blocks = ["0.0.0.0/0"]

  tags = {
    Environment = "dev"
  }
}
```

#### Auto Scaling Group (ASG)
- **Module:** `components/asg`
- **Description:** Launch Template and ASG connected to ALB target groups, restricted to ALB ingress.

```hcl
module "asg" {
  source                = "github.com/Ajaytekam/aws_terraform_modules//components/asg?ref=main"
  name                  = "web-asg"
  vpc_id                = module.vpc.vpc_id
  private_subnet_ids    = module.vpc.private_subnet_ids
  # architecture        = "x86_64"     # Optional: "x86_64" (amd64) or "arm64" (defaults to "x86_64")
  # instance_type       = "t3.micro"   # Optional: defaults to t3.micro for x86_64, t4g.micro for arm64
  # ami_id              = "ami-xxxxxx" # Optional: dynamically fetched if omitted
  app_port              = 80
  alb_security_group_id = module.alb.alb_security_group_id
  target_group_arns     = [module.alb.target_group_arn]
  min_size              = 1
  max_size              = 4
  desired_capacity      = 2
  volume_size           = 20

  # Startup initialization script file (or use inline commands via user_data)
  user_data_file        = "${path.module}/scripts/start.sh"

  tags = {
    Environment = "dev"
  }
}
```

---

### 4. Database

#### Relational Database Service (RDS)
- **Module:** `components/rds`
- **Description:** RDS instance (Postgres/MySQL) with DB subnet group, security group, and gp3 encrypted storage.

```hcl
module "rds" {
  source              = "github.com/Ajaytekam/aws_terraform_modules//components/rds?ref=main"
  db_name             = "app-db-instance"
  database_name       = "appdb"
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  engine              = "postgres"
  engine_version      = "15.4"
  instance_class      = "db.t3.micro"
  allocated_storage   = 20
  port                = 5432
  username            = "dbadmin"
  password            = "ReplaceWithSecurePassword123!"
  allowed_cidr_blocks = ["10.0.0.0/16"]
  skip_final_snapshot = true

  tags = {
    Environment = "dev"
  }
}
```

---

### 5. Containers & Serverless

#### AWS Lambda Function
- **Module:** `components/lambda_functions`
- **Description:** Lambda function with IAM execution role and CloudWatch logging permissions.

```hcl
module "lambda" {
  source        = "github.com/Ajaytekam/aws_terraform_modules//components/lambda_functions?ref=main"
  function_name = "order-processor"
  runtime       = "nodejs20.x"
  handler       = "index.handler"
  filename      = "lambda.zip"
  timeout       = 10
  memory_size   = 128
  environment_variables = {
    STAGE = "dev"
  }

  tags = {
    Environment = "dev"
  }
}
```

#### Amazon ECR (Elastic Container Registry)
- **Module:** `components/ecr`
- **Description:** Private container registry with image scanning on push.

```hcl
module "ecr" {
  source          = "github.com/Ajaytekam/aws_terraform_modules//components/ecr?ref=main"
  repository_name = "backend-service"
  mutability      = "MUTABLE"

  tags = {
    Environment = "dev"
  }
}
```

#### Amazon EKS (Elastic Kubernetes Service)
- **Module:** `components/eks`
- **Description:** Managed Kubernetes cluster with IAM roles and managed worker node group.

```hcl
module "eks" {
  source             = "github.com/Ajaytekam/aws_terraform_modules//components/eks?ref=main"
  cluster_name       = "main-eks-cluster"
  kubernetes_version = "1.29"
  subnet_ids         = module.vpc.private_subnet_ids
  instance_types     = ["t3.medium"]
  desired_size       = 2
  min_size           = 1
  max_size           = 4
}
```

---

### 6. Edge & Web Services

#### Amazon API Gateway (HTTP API)
- **Module:** `components/api_gateway`
- **Description:** Serverless HTTP API v2 with automatic deployment stage.

```hcl
module "api_gateway" {
  source   = "github.com/Ajaytekam/aws_terraform_modules//components/api_gateway?ref=main"
  api_name = "customer-http-api"

  tags = {
    Environment = "dev"
  }
}
```

#### Amazon CloudFront Distribution
- **Module:** `components/cloudfront`
- **Description:** CDN distribution for S3 bucket or custom origin with HTTPS redirect.

```hcl
module "cloudfront" {
  source             = "github.com/Ajaytekam/aws_terraform_modules//components/cloudfront?ref=main"
  origin_domain_name = "my-bucket.s3.amazonaws.com"
  origin_id          = "s3-static-origin"

  tags = {
    Environment = "dev"
  }
}
```

#### Amazon Route 53 DNS Record
- **Module:** `components/route53`
- **Description:** Route 53 DNS resource record.

```hcl
module "route53_record" {
  source      = "github.com/Ajaytekam/aws_terraform_modules//components/route53?ref=main"
  zone_id     = "Z0123456789ABCDEF"
  record_name = "api.example.com"
  record_type = "CNAME"
  ttl         = 300
  records     = [module.alb.alb_dns_name]
}
```

#### AWS Amplify
- **Module:** `components/amplify`
- **Description:** Fully managed web app hosting connected to a GitHub repository branch.

```hcl
module "amplify_app" {
  source         = "github.com/Ajaytekam/aws_terraform_modules//components/amplify?ref=main"
  app_name       = "my-frontend-portal"
  repository_url = "https://github.com/my-org/portal-ui"
  github_token   = "ghp_PersonalAccessToken"
  branch_name    = "main"

  tags = {
    Environment = "dev"
  }
}
```

---

### 7. Messaging & Event-Driven Architecture

#### Amazon SQS (Simple Queue Service)
- **Module:** `components/sqs`
- **Description:** Standard SQS queue with an integrated Dead-Letter Queue (DLQ) and SSE encryption.

```hcl
module "sqs" {
  source                     = "github.com/Ajaytekam/aws_terraform_modules//components/sqs?ref=main"
  name                       = "task-processing-queue"
  visibility_timeout_seconds = 30
  message_retention_seconds  = 345600 # 4 days
  receive_wait_time_seconds  = 20     # Long polling
  enable_dlq                 = true
  max_receive_count          = 5

  tags = {
    Environment = "dev"
  }
}
```

#### Amazon SNS (Simple Notification Service)
- **Module:** `components/sns`
- **Description:** Encrypted SNS topic with optional email, Lambda, or SQS subscriptions.

```hcl
module "sns" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/sns?ref=main"
  name   = "critical-alerts-topic"
  subscriptions = {
    devops_email = {
      protocol = "email"
      endpoint = "devops-alerts@example.com"
    }
  }

  tags = {
    Environment = "dev"
  }
}
```

#### Amazon EventBridge
- **Module:** `components/eventbridge`
- **Description:** Event bus, event rule (cron or pattern), and event target (SQS, SNS, Lambda).

```hcl
module "eventbridge" {
  source              = "github.com/Ajaytekam/aws_terraform_modules//components/eventbridge?ref=main"
  create_custom_bus   = true
  bus_name            = "app-event-bus"
  rule_name           = "daily-midnight-trigger"
  rule_description    = "Fires daily at 00:00 UTC"
  schedule_expression = "cron(0 0 * * ? *)"
  target_arn          = module.sqs.queue_arn

  tags = {
    Environment = "dev"
  }
}
```

---

### 8. Identity & Access Management (IAM)

#### IAM Users
- **Module:** `components/iam_user`
- **Description:** Creates IAM users with `force_destroy` enabled.

```hcl
module "iam_users" {
  source    = "github.com/Ajaytekam/aws_terraform_modules//components/iam_user?ref=main"
  usernames = ["developer.one", "developer.two"]

  tags = {
    Environment = "dev"
  }
}
```

#### IAM Custom Policy
- **Module:** `components/iam_policy`
- **Description:** Declarative IAM policy generator with actions, resources, and condition support.

```hcl
module "s3_read_policy" {
  source             = "github.com/Ajaytekam/aws_terraform_modules//components/iam_policy?ref=main"
  policy_name        = "S3ReadOnlyAppPolicy"
  policy_description = "Grants read access to S3"
  statements = [
    {
      sid       = "AllowS3Read"
      effect    = "Allow"
      actions   = ["s3:GetObject", "s3:ListBucket"]
      resources = ["*"]
    }
  ]

  tags = {
    Environment = "dev"
  }
}
```

#### IAM Group
- **Module:** `components/iam_group`
- **Description:** IAM group with user memberships and attached policy ARNs.

```hcl
module "iam_group" {
  source      = "github.com/Ajaytekam/aws_terraform_modules//components/iam_group?ref=main"
  group_name  = "engineering-team"
  members     = module.iam_users.user_names
  policy_arns = [
    "arn:aws:iam::aws:policy/ReadOnlyAccess",
    module.s3_read_policy.policy_arn
  ]
}
```

#### IAM Role
- **Module:** `components/iam_role` ([Module Documentation](./components/iam_role/README.md))
- **Description:** Creates an IAM role with flexible trust policies (AWS services, cross-account/IAM principals with optional External ID & MFA, federated principals, or raw JSON), managed/inline policies, and an optional EC2 instance profile.

```hcl
module "ec2_app_role" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/iam_role?ref=main"
  role_name               = "ec2-app-role"
  role_description        = "IAM role for application EC2 instances"
  trusted_role_services   = ["ec2.amazonaws.com"]
  create_instance_profile = true

  policy_arns = [
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
    module.s3_read_policy.policy_arn
  ]

  inline_policy_statements = [
    {
      sid       = "AllowSecretsRead"
      effect    = "Allow"
      actions   = ["secretsmanager:GetSecretValue"]
      resources = ["arn:aws:secretsmanager:us-east-1:123456789012:secret:app/*"]
    }
  ]

  tags = {
    Environment = "dev"
  }
}
```

#### GitHub Actions OIDC Provider & Role
- **Module:** `components/iam_oidc`
- **Description:** Registers GitHub as an OIDC Identity Provider with dynamic TLS thumbprint verification, creates an IAM Role with a scoped trust policy (supporting standard names and immutable `@id` subject tokens), and attaches permission policies for keyless CI/CD.
- **Smart Existence Check:** When `create_oidc_provider = true`, the module automatically checks whether `token.actions.githubusercontent.com` already exists in your AWS account. If it already exists, creation is safely skipped and the existing provider is reused, completely avoiding AWS `EntityAlreadyExists` errors.

**Option A: Custom Policy Deployment (Recommended with `custom_role_policy_json`)**
```hcl
# 1. Define custom scoped permissions using an IAM policy document
data "aws_iam_policy_document" "ci_deploy_permissions" {
  statement {
    sid    = "AllowS3FrontendDeploy"
    effect = "Allow"
    actions = [
      "s3:PutObject",
      "s3:GetObject",
      "s3:ListBucket",
      "s3:DeleteObject"
    ]
    resources = [
      "arn:aws:s3:::my-frontend-bucket",
      "arn:aws:s3:::my-frontend-bucket/*"
    ]
  }

  statement {
    sid    = "AllowECRImagePush"
    effect = "Allow"
    actions = [
      "ecr:GetAuthorizationToken",
      "ecr:BatchCheckLayerAvailability",
      "ecr:GetDownloadUrlForLayer",
      "ecr:BatchGetImage",
      "ecr:PutImage",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload"
    ]
    resources = ["*"]
  }
}

# 2. Deploy OIDC provider and attach the custom inline policy
module "github_oidc" {
  source     = "github.com/Ajaytekam/aws_terraform_modules//components/iam_oidc?ref=main"
  role_name  = "github-actions-deploy-role"
  repository = "Ajaytekam/aws_terraform_modules"
  branches   = ["main"] # Or ["*"] to allow all branches

  # Automatically checks if provider exists; creates if absent, reuses if already present
  create_oidc_provider    = true
  check_existing_provider = true # Default is true

  # Attach the custom inline policy JSON
  custom_role_policy_json = data.aws_iam_policy_document.ci_deploy_permissions.json

  tags = {
    Environment = "dev"
  }
}

output "github_oidc_role_arn" {
  value = module.github_oidc.role_arn
}

output "oidc_provider_created" {
  value = module.github_oidc.oidc_provider_created # false if already existed, true if created
}
```

**Option B: Pure Terraform (Skip Provider Creation Manually)**
```hcl
module "github_oidc_existing" {
  source     = "github.com/Ajaytekam/aws_terraform_modules//components/iam_oidc?ref=main"
  role_name  = "github-actions-deploy-role"
  repository = "Ajaytekam/aws_terraform_modules"
  branches   = ["main"]

  # Explicitly skip provider creation without running external script checks
  create_oidc_provider = false
  # existing_oidc_provider_arn is optional: automatically computed as arn:aws:iam::<account_id>:oidc-provider/token.actions.githubusercontent.com

  policy_arns = [
    "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
  ]
}
```
 
**Usage of create OIDC Provider variable :**   

The other option is to set both variables off, so in that way it will check if OIDC provider exists or not then based on the result, will create or skip the provdier creation.

```hcl
module "github_oidc_existing" {
  source     = "github.com/Ajaytekam/aws_terraform_modules//components/iam_oidc?ref=main"
  role_name  = "github-actions-deploy-role"
  repository = "Ajaytekam/aws_terraform_modules"
  branches   = ["main"]

  policy_arns = [
    "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
  ]
}
```
 

---

### 9. Monitoring & Observability

#### Amazon CloudWatch
- **Module:** `components/cloudwatch`
- **Description:** CloudWatch Log Group with configurable retention and optional CPU metric alarms.

```hcl
module "cloudwatch" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/cloudwatch?ref=main"
  log_group_name    = "/aws/app/backend-service"
  retention_in_days = 30
  create_cpu_alarm  = true

  tags = {
    Environment = "dev"
  }
}
```

---

### Complete End-to-End Architecture Example

Below is a combined example showing how to compose multiple modules together from GitHub (VPC + S3 + RDS + ALB + ASG):

```hcl
# 1. Base VPC
module "vpc" {
  source   = "github.com/Ajaytekam/aws_terraform_modules//components/vpc?ref=main"
  name     = "production"
  vpc_cidr = "10.0.0.0/16"
}

# 2. S3 Bucket for App Assets
module "app_storage" {
  source      = "github.com/Ajaytekam/aws_terraform_modules//components/s3_buckets?ref=main"
  bucket_name = "my-company-prod-assets-2026"
  versioning  = true
}

# 3. Application Load Balancer
module "alb" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/alb?ref=main"
  name              = "prod-web-alb"
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  target_port       = 80
}

# 4. Auto Scaling Group linked to ALB
module "asg" {
  source                = "github.com/Ajaytekam/aws_terraform_modules//components/asg?ref=main"
  name                  = "prod-web-asg"
  vpc_id                = module.vpc.vpc_id
  private_subnet_ids    = module.vpc.private_subnet_ids
  # ami_id automatically defaults to the latest Amazon Linux 2023
  alb_security_group_id = module.alb.alb_security_group_id
  target_group_arns     = [module.alb.target_group_arn]
  desired_capacity      = 2
}

# 5. RDS Database in Private Subnets
module "database" {
  source         = "github.com/Ajaytekam/aws_terraform_modules//components/rds?ref=main"
  db_name        = "prod-db-instance"
  database_name  = "proddb"
  vpc_id         = module.vpc.vpc_id
  subnet_ids     = module.vpc.private_subnet_ids
  instance_class = "db.t3.micro"
  password       = "ReplaceWithSecurePassword123!"
}
```

---

### Standard Terraform Workflow

```bash
# Initialize and download modules from GitHub and provider plugins
terraform init

# If you push new changes to GitHub, upgrade cached modules:
terraform init -upgrade

# Validate configuration syntax
terraform validate

# Preview changes before applying
terraform plan

# Apply infrastructure changes
terraform apply

# Destroy resources when done
terraform destroy
```

## License

This project is licensed under the [MIT License](./LICENSE).
