# AWS Auto Scaling Group Terraform Module (`components/asg`)

Creates an AWS Auto Scaling Group with a Launch Template, dedicated Security Group restricting ingress to an ALB, dynamic Amazon Linux 2023 AMI lookup, IMDSv2 enforcement, encrypted `gp3` root storage, flexible user data bootstrapping, and a CPU target tracking scaling policy.

---

## Features

- **Launch Template & Auto Scaling Group**:
  - Creates an `aws_launch_template` and `aws_autoscaling_group` using `$Latest` with `create_before_destroy` enabled and `ignore_changes = [desired_capacity]`
  - Launches instances without public IPs (`associate_public_ip_address = false`) in `private_subnet_ids`
  - Uses `ELB` health checks (`health_check_grace_period = 300`) and registers instances with `target_group_arns`
- **Dynamic AMI & Instance Type Defaults**:
  - Looks up the latest Amazon Linux 2023 HVM AMI when `ami_id` is omitted, supporting `x86_64` (`amd64`) and `arm64` via `architecture`
  - Automatically defaults `instance_type` to `t3.micro` for `x86_64`/`amd64` or `t4g.micro` for `arm64` when omitted
- **Security & Storage Hardening**:
  - Dedicated `aws_security_group` allowing TCP ingress on `app_port` only from `alb_security_group_id`
  - Enforces IMDSv2 (`http_tokens = "required"`, `http_put_response_hop_limit = 1`)
  - Encrypted `gp3` root EBS volume (`/dev/xvda`, `delete_on_termination = true`) sized via `volume_size`
- **Flexible User Data & CPU Scaling**:
  - Supports inline `user_data`, `user_data_file` / `start_script_file`, and `templatefile` rendering with `user_data_vars`
  - Attaches an `aws_autoscaling_policy` (`TargetTrackingScaling`) targeting `70.0`% `ASGAverageCPUUtilization`

---

## Usage Examples

### 1. Basic Web Application ASG with Dynamic AMI

```hcl
module "app_asg" {
  source                = "github.com/Ajaytekam/aws_terraform_modules//components/asg?ref=main"
  name                  = "web-app"
  vpc_id                = module.vpc.vpc_id
  private_subnet_ids    = module.vpc.private_subnet_ids
  alb_security_group_id = module.alb.security_group_id
  target_group_arns     = [module.alb.target_group_arn]
  iam_instance_profile  = module.iam_role.instance_profile_name

  app_port         = 8080
  min_size         = 2
  max_size         = 6
  desired_capacity = 2

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
  }
}
```

### 2. ARM64 ASG with Templated User Data File

```hcl
module "arm_worker_asg" {
  source                = "github.com/Ajaytekam/aws_terraform_modules//components/asg?ref=main"
  name                  = "arm-worker"
  vpc_id                = module.vpc.vpc_id
  private_subnet_ids    = module.vpc.private_subnet_ids
  alb_security_group_id = module.alb.security_group_id
  target_group_arns     = [module.alb.target_group_arn]

  architecture  = "arm64"
  instance_type = "t4g.small"
  volume_size   = 30

  user_data_file = "${path.module}/templates/bootstrap.sh.tftpl"
  user_data_vars = {
    app_port = 80
    env      = "staging"
  }

  tags = {
    Environment = "staging"
  }
}
```

### 3. Custom AMI with Inline User Data

```hcl
module "custom_ami_asg" {
  source                = "github.com/Ajaytekam/aws_terraform_modules//components/asg?ref=main"
  name                  = "custom-api"
  vpc_id                = module.vpc.vpc_id
  private_subnet_ids    = module.vpc.private_subnet_ids
  alb_security_group_id = module.alb.security_group_id
  target_group_arns     = [module.alb.target_group_arn]

  ami_id        = "ami-0abcdef1234567890"
  instance_type = "t3.medium"
  user_data     = "#!/bin/bash\nsystemctl restart my-service\n"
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
| `name` | Name for the Auto Scaling Group resources | `string` | n/a | yes |
| `vpc_id` | VPC ID where the ASG instances will be launched | `string` | n/a | yes |
| `private_subnet_ids` | Subnet IDs for the ASG instances | `list(string)` | n/a | yes |
| `ami_id` | AMI ID for launch template. If omitted, the latest Amazon Linux 2023 AMI is used. | `string` | `null` | no |
| `architecture` | CPU architecture for the dynamic AMI lookup: `'x86_64'` (`amd64`) or `'arm64'`. | `string` | `"x86_64"` | no |
| `instance_type` | EC2 instance size. If omitted, defaults to `t4g.micro` for `arm64` and `t3.micro` for `x86_64`/`amd64`. | `string` | `null` | no |
| `app_port` | Port the application listens on | `number` | `80` | no |
| `alb_security_group_id` | Security group ID of the ALB to allow ingress from | `string` | n/a | yes |
| `target_group_arns` | Target group ARNs to register the ASG instances with | `list(string)` | n/a | yes |
| `min_size` | Minimum number of instances | `number` | `1` | no |
| `max_size` | Maximum number of instances | `number` | `4` | no |
| `desired_capacity` | Desired number of instances | `number` | `2` | no |
| `volume_size` | EBS volume size in GB | `number` | `20` | no |
| `user_data` | User data script to bootstrap instances (can also be a path to a script file) | `string` | `null` | no |
| `user_data_file` | Path to a start script / user data file to bootstrap instances. Supports plain shell scripts or templated scripts. | `string` | `null` | no |
| `start_script_file` | Alias for `user_data_file`. Path to a start script file to bootstrap instances. | `string` | `null` | no |
| `user_data_vars` | Optional map of variables to render into the user data template file | `map(any)` | `{}` | no |
| `iam_instance_profile` | IAM instance profile name | `string` | `null` | no |
| `tags` | Tags to attach to resources | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `asg_id` | ID of the created Auto Scaling Group |
| `asg_name` | Name of the created Auto Scaling Group |
| `asg_security_group_id` | ID of the security group created for the ASG instances |
| `ami_id` | The AMI ID used for the launch template |
| `ami_architecture` | The architecture of the selected AMI |
