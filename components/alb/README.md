# AWS Application Load Balancer Terraform Module (`components/alb`)

Creates an AWS Application Load Balancer (ALB) with a dedicated security group, an HTTP target group with configurable health checks, and a port 80 HTTP listener that forwards traffic to the target group.

---

## Features

- **Managed Security Group**:
  - Creates `<name>-alb-sg` in `vpc_id` allowing inbound TCP ports `80` (HTTP) and `443` (HTTPS) from `allowed_cidr_blocks` and all outbound traffic (`0.0.0.0/0`).
- **Application Load Balancer**:
  - Provisions an internet-facing or internal (`internal`) `application` load balancer across `public_subnet_ids` with optional `enable_deletion_protection`.
- **Target Group & Health Checks**:
  - Creates an HTTP target group (`<name>-tg`) on `target_port` with health checks configured on `health_check_path` (`interval = 30`, `timeout = 5`, `healthy_threshold = 3`, `unhealthy_threshold = 3`, `matcher = "200-399"`).
- **HTTP Listener**:
  - Configures an `HTTP` listener on port `80` forwarding requests to the target group.

---

## Usage Examples

### 1. Internet-Facing ALB with Default HTTP Health Check

```hcl
module "web_alb" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/alb?ref=main"
  name              = "web-app"
  vpc_id            = "vpc-0123456789abcdef0"
  public_subnet_ids = ["subnet-0123456789abcdef0", "subnet-0fedcba9876543210"]

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Custom Target Port, Health Check Path, and Restricted CIDR Access

```hcl
module "api_alb" {
  source                     = "github.com/Ajaytekam/aws_terraform_modules//components/alb?ref=main"
  name                       = "api-gateway"
  vpc_id                     = "vpc-0123456789abcdef0"
  public_subnet_ids          = ["subnet-0123456789abcdef0", "subnet-0fedcba9876543210"]
  target_port                = 8080
  health_check_path          = "/healthz"
  allowed_cidr_blocks        = ["203.0.113.0/24"]
  enable_deletion_protection = true

  tags = {
    Environment = "prod"
    Service     = "api"
  }
}
```

### 3. Internal ALB

```hcl
module "internal_alb" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/alb?ref=main"
  name              = "internal-svc"
  vpc_id            = "vpc-0123456789abcdef0"
  public_subnet_ids = ["subnet-0aaa1111222233334", "subnet-0bbb1111222233334"]
  internal          = true
  target_port       = 3000
  health_check_path = "/ready"
}
```

---

## Requirements

| Name | Version |
| :--- | :--- |
| terraform | >= 1.5.0 |
| aws | >= 5.0 |

---

## Inputs

| Name | Description | Type | Default | Required |
| :--- | :--- | :--- | :--- | :---: |
| `name` | Name prefix for the ALB | `string` | `n/a` | yes |
| `vpc_id` | VPC ID where the ALB, security group, and target group are created | `string` | `n/a` | yes |
| `public_subnet_ids` | List of subnet IDs attached to the ALB | `list(string)` | `n/a` | yes |
| `internal` | Whether the ALB is internal rather than internet-facing | `bool` | `false` | no |
| `target_port` | Port on which targets receive HTTP traffic from the target group | `number` | `80` | no |
| `health_check_path` | Destination path for HTTP target group health checks | `string` | `"/"` | no |
| `allowed_cidr_blocks` | List of CIDR blocks allowed to reach ports `80` and `443` on the ALB security group | `list(string)` | `["0.0.0.0/0"]` | no |
| `enable_deletion_protection` | Enable deletion protection on the ALB | `bool` | `false` | no |
| `tags` | Tags to attach to the ALB, security group, and target group | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `alb_dns_name` | DNS name of the created ALB |
| `alb_arn` | ARN of the created ALB |
| `target_group_arn` | ARN of the created HTTP target group |
| `alb_security_group_id` | ID of the security group attached to the ALB |
