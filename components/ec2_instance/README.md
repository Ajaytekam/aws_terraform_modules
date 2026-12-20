# AWS EC2 Instance Terraform Module (`components/ec2_instance`)

Creates an AWS EC2 instance with automatic Amazon Linux 2023 AMI discovery, optional SSH key pair generation or import, flexible security group and Network ACL management, templated user data support, and built-in AWS Systems Manager (SSM) connectivity for public or private subnets.

---

## Features

- **Dynamic AMI & Instance Sizing**:
  - Automatically fetches the latest Amazon Linux 2023 AMI when `ami_id` is omitted, supporting `x86_64` (`amd64`) and `arm64` architectures
  - Defaults `instance_type` to `t3.micro` (`x86_64`/`amd64`) or `t4g.micro` (`arm64`) when not explicitly specified
  - Configures an encrypted `gp3` root EBS volume (`delete_on_termination = true`) with configurable `volume_size`
- **Key Pair Management**:
  - Generates a 4096-bit RSA key pair via `tls_private_key` and registers an `aws_key_pair` when `create_key_pair = true` (and `public_key` is omitted)
  - Imports user-supplied public key material via `public_key` or references an existing AWS key pair via `key_name`
- **User Data & Bootstrapping**:
  - Supports inline `user_data`, external script files (`user_data_file` / `start_script_file`), or both combined
  - Renders Terraform templates when `user_data_vars` is provided and supports replacement via `user_data_replace_on_change`
- **IAM Role & Instance Profile Management**:
  - Assign an existing IAM role directly by name or ARN via `iam_role_name` (automatically creates and attaches an `aws_iam_instance_profile`), or pass an existing `iam_instance_profile`
  - Create and attach a custom EC2 IAM role directly via `create_iam_role`, `iam_role_policy_arns`, `iam_role_policy_json`, `custom_iam_role_name`, and `iam_role_permissions_boundary`
- **AWS Systems Manager (SSM) Connectivity**:
  - **Public Subnets** (`enable_ssm_public = true`): Provisions an IAM role and instance profile with `AmazonSSMManagedInstanceCore` and enables a public IP by default
  - **Private Subnets** (`enable_ssm_private = true`): Provisions the SSM IAM role and instance profile, disables public IP association by default, and optionally creates VPC Interface Endpoints (`ssm`, `ssmmessages`, `ec2messages`) with a dedicated endpoint security group (`create_ssm_endpoints = true`)
- **Security Group & Network ACL Rules**:
  - Creates a dedicated `aws_security_group` with declarative `ingress_rules` and `egress_rules`, plus optional `additional_security_group_ids` and `allow_all_egress` control
  - Optionally opens port `22` in both the security group and the subnet's Network ACL (`enable_public_ssh = true` / `enable_ssh = true`) with automatic NACL discovery or explicit `network_acl_id`

---

## Usage Examples

### 1. Public Web Server with Generated Key Pair & Custom Ingress

```hcl
module "web_server" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"

  name                    = "web-server-01"
  vpc_id                  = module.vpc.vpc_id
  subnet_id               = module.vpc.public_subnet_ids[0]
  architecture            = "arm64"
  instance_type           = "t4g.small"
  volume_size             = 30
  create_key_pair         = true
  enable_public_ssh       = true
  ssh_allowed_cidr_blocks = ["203.0.113.10/32"]

  ingress_rules = [
    {
      description = "HTTPS from anywhere"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Private Instance with SSM VPC Endpoints & Templated User Data

```hcl
module "private_app" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"

  name                 = "private-app-01"
  vpc_id               = module.vpc.vpc_id
  subnet_id            = module.vpc.private_subnet_ids[0]
  enable_ssm_private   = true
  create_ssm_endpoints = true
  private_subnet_ids   = module.vpc.private_subnet_ids

  user_data_file = "${path.module}/scripts/init.sh.tftpl"
  user_data_vars = {
    app_env = "prod"
  }

  tags = {
    Environment = "prod"
  }
}
```

### 3. Public SSM Instance with Custom AMI, Existing Key & Restricted Egress

```hcl
module "bastion_ssm" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"

  name                        = "bastion-ssm"
  vpc_id                      = module.vpc.vpc_id
  subnet_id                   = module.vpc.public_subnet_ids[0]
  ami_id                      = "ami-0123456789abcdef0"
  instance_type               = "t3.micro"
  key_name                    = "existing-ops-key"
  enable_ssm_public           = true
  user_data                   = "#!/bin/bash\ndnf update -y"
  user_data_replace_on_change = true

  additional_security_group_ids = ["sg-0123456789abcdef0"]
  allow_all_egress              = false
  egress_rules = [
    {
      description = "HTTPS outbound"
      from_port   = 443
      to_port     = 443
      protocol    = "tcp"
      cidr_blocks = ["0.0.0.0/0"]
    }
  ]

  tags = {
    Role = "bastion"
  }
}
```

### 4. Custom IAM Role Assignment (External Role or Inline Policies)

```hcl
# Choice A: Assign an existing IAM role (e.g., created with components/iam_role)
module "ec2_with_existing_role" {
  source        = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name          = "app-server-existing-role"
  vpc_id        = module.vpc.vpc_id
  subnet_id     = module.vpc.private_subnet_ids[0]
  iam_role_name = module.ec2_app_role.role_name
}

# Choice B: Let ec2_instance create a custom IAM role with managed + inline policies (and SSM)
module "ec2_with_custom_role" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/ec2_instance?ref=main"
  name              = "app-server-custom-role"
  vpc_id            = module.vpc.vpc_id
  subnet_id         = module.vpc.public_subnet_ids[0]
  enable_ssm_public = true

  custom_iam_role_name = "app-server-ec2-role"
  iam_role_policy_arns = [
    "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
  ]
  iam_role_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = ["arn:aws:secretsmanager:us-east-1:123456789012:secret:app/*"]
      }
    ]
  })
}
```

---

## Requirements

| Name | Version |
| :--- | :--- |
| terraform | >= 1.5.0 |
| aws | >= 5.0 |
| tls | >= 4.0 |

---

## Inputs

| Name | Description | Type | Default | Required |
| :--- | :--- | :--- | :--- | :---: |
| `name` | Name for the EC2 instance and associated resources | `string` | n/a | yes |
| `vpc_id` | ID of the VPC where the security group is created | `string` | n/a | yes |
| `subnet_id` | Subnet ID where the instance will be launched | `string` | n/a | yes |
| `ami_id` | AMI ID for the EC2 instance. If omitted, the latest Amazon Linux 2023 AMI is dynamically fetched | `string` | `null` | no |
| `architecture` | CPU architecture for the dynamic AMI lookup (`x86_64`, `amd64`, or `arm64`) | `string` | `"x86_64"` | no |
| `instance_type` | EC2 instance size. Defaults to `t4g.micro` for `arm64` and `t3.micro` for `x86_64`/`amd64` | `string` | `null` | no |
| `volume_size` | Size of the root EBS volume in GB | `number` | `20` | no |
| `iam_instance_profile` | Existing IAM instance profile name to associate with the instance (takes precedence over `iam_role_name` and module-created roles) | `string` | `null` | no |
| `iam_role_name` | Name (or ARN) of an existing custom IAM role to assign to the EC2 instance (creates an instance profile automatically) | `string` | `null` | no |
| `create_iam_role` | Whether to create a new IAM role for this EC2 instance (auto-enabled when policies or SSM are configured) | `bool` | `false` | no |
| `custom_iam_role_name` | Optional custom name for the IAM role created by this module | `string` | `null` | no |
| `iam_role_policy_arns` | List of IAM policy ARNs to attach to the custom IAM role created by this module | `list(string)` | `[]` | no |
| `iam_role_policy_json` | Optional custom inline IAM policy JSON document to attach to the IAM role created by this module | `string` | `null` | no |
| `iam_role_permissions_boundary` | Optional ARN of the permissions boundary policy to attach to the IAM role created by this module | `string` | `null` | no |
| `create_key_pair` | Automatically generate a new SSH private/public key pair | `bool` | `false` | no |
| `key_name` | Name of an existing AWS Key Pair or custom name for the new key | `string` | `null` | no |
| `public_key` | Existing public key material (e.g., `file("~/.ssh/id_rsa.pub")`) to import into AWS | `string` | `null` | no |
| `user_data` | User data script or initialization commands to execute on first boot (can also be a path to a script file) | `string` | `null` | no |
| `user_data_file` | Path to a start script or user data file to execute on first boot (supports plain or templated scripts) | `string` | `null` | no |
| `start_script_file` | Alias for `user_data_file`. Path to a start script file to execute on first boot | `string` | `null` | no |
| `user_data_vars` | Optional map of variables to render into the user data template file | `map(any)` | `{}` | no |
| `user_data_replace_on_change` | Recreate the instance if the user data script changes | `bool` | `null` | no |
| `enable_ssm_public` | Enable AWS Systems Manager (SSM) for instances in public subnets (provisions IAM profile with `AmazonSSMManagedInstanceCore`) | `bool` | `false` | no |
| `enable_ssm_private` | Enable SSM for instances in private subnets (provisions IAM profile and required VPC Interface Endpoints) | `bool` | `false` | no |
| `create_ssm_endpoints` | Whether to create VPC Interface Endpoints when `enable_ssm_private` is `true` | `bool` | `true` | no |
| `private_subnet_ids` | List of private subnet IDs for the SSM VPC Endpoints (defaults to `[var.subnet_id]`) | `list(string)` | `[]` | no |
| `enable_public_ssh` | If `true`, opens port 22 in both the Security Group and the subnet's Network ACL | `bool` | `false` | no |
| `network_acl_id` | Network ACL ID of the subnet. If omitted and `enable_public_ssh` is `true`, discovered automatically | `string` | `null` | no |
| `nacl_ssh_rule_number` | Rule number for the SSH ingress rule in the Network ACL | `number` | `90` | no |
| `enable_ssh` | Legacy alias for `enable_public_ssh`. Opens port 22 in both Security Group and NACL | `bool` | `null` | no |
| `ssh_allowed_cidr_blocks` | CIDR blocks allowed for inbound SSH traffic | `list(string)` | `["0.0.0.0/0"]` | no |
| `ingress_rules` | List of custom ingress rules to add to the EC2 instance security group | `list(object)` | `[]` | no |
| `egress_rules` | List of custom egress rules to add to the EC2 instance security group (replaces default allow-all rule when `allow_all_egress` is `null`) | `list(object)` | `[]` | no |
| `allow_all_egress` | Whether to include the default allow-all outbound rule (`0.0.0.0/0`). Defaults to `true` when `egress_rules` is empty | `bool` | `null` | no |
| `additional_security_group_ids` | Optional list of existing Security Group IDs to attach to the EC2 instance | `list(string)` | `[]` | no |
| `associate_public_ip_address` | Whether to associate a public IP address with the instance | `bool` | `null` | no |
| `tags` | Tags to attach to the instance and security group | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `instance_id` | The ID of the EC2 instance |
| `security_group_id` | The ID of the security group created by this module |
| `security_group_ids` | All security group IDs attached to the EC2 instance |
| `private_ip` | The private IP address of the EC2 instance |
| `public_ip` | The public IP address of the EC2 instance |
| `key_name` | The name of the key pair attached to the instance |
| `private_key_pem` | The generated private key in PEM format (only available when `create_key_pair = true`) |
| `private_key_openssh` | The generated private key in OpenSSH format (only available when `create_key_pair = true`) |
| `ami_id` | The AMI ID used for the EC2 instance |
| `ami_architecture` | The architecture of the selected AMI |
| `iam_instance_profile` | The IAM instance profile name attached to the instance |
| `iam_role_name` | The IAM role name associated with the instance (created or assigned via `iam_role_name`) |
| `iam_role_arn` | The ARN of the IAM role created by this module (`null` if an external role or instance profile was provided) |
| `ssm_vpc_endpoint_ids` | Map of created SSM VPC Endpoint names to IDs (when `enable_ssm_private = true`) |
