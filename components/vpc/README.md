# AWS VPC Terraform Module (`components/vpc`)

Creates an AWS VPC with an Internet Gateway, configurable public and private subnets (defaults to 2 public and 1 private subnet across available Availability Zones), an optional NAT Gateway (`enable_nat_gateway`), route tables, standalone Network ACL rules, a locked-down default security group, and a baseline internal security group.

---

## Features

- **Core VPC & Internet Access**:
  - Creates an `aws_vpc` with DNS hostnames and DNS support enabled (`enable_dns_hostnames = true`, `enable_dns_support = true`)
  - Attaches an `aws_internet_gateway` to the VPC
- **Multi-AZ Subnets & Routing**:
  - Provisions `public_subnet_count` public subnets (`default = 2`, `map_public_ip_on_launch = true`) and `private_subnet_count` private subnets (`default = 1`) distributed across available Availability Zones using `cidrsubnet(var.vpc_cidr, 4, ...)` (up to 8 of each without CIDR collisions when scaling)
  - Optionally creates an `aws_eip` and `aws_nat_gateway` in the first public subnet (and routes `0.0.0.0/0` from the private route table) only when `enable_nat_gateway = true` (disabled by default to avoid unnecessary NAT Gateway costs)
  - Configures dedicated public and private route tables and subnet route table associations (exposing `private_route_table_id` for custom NAT instances like `fck-nat`)
- **Network ACLs (Standalone Rules)**:
  - Public NACL allowing inbound HTTP (`80`), HTTPS (`443`), ephemeral TCP return traffic (`1024-65535`), and all outbound traffic
  - Private NACL allowing all inbound VPC CIDR traffic, ephemeral TCP return traffic (`1024-65535`), and all outbound traffic
  - Uses standalone `aws_network_acl_rule` resources so external modules can add rules without rule conflicts
- **Security Groups**:
  - Locks down `aws_default_security_group` with empty ingress and egress rules to deny all traffic by default
  - Creates a baseline security group (`<name>-baseline-sg`) allowing internal traffic from itself and `var.vpc_cidr`, plus all outbound traffic

---

## Usage Examples

### 1. Basic VPC with Default CIDR (`10.0.0.0/16`)

```hcl
module "vpc" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/vpc?ref=main"
  name   = "app-dev"
}
```

### 2. Custom Subnet Counts & NAT Gateway Enabled

```hcl
module "prod_vpc" {
  source               = "github.com/Ajaytekam/aws_terraform_modules//components/vpc?ref=main"
  name                 = "app-prod"
  vpc_cidr             = "10.20.0.0/16"
  public_subnet_count  = 3
  private_subnet_count = 2
  enable_nat_gateway   = true

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
  }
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
| `name` | Prefix name for the VPC resources | `string` | n/a | yes |
| `vpc_cidr` | CIDR block for the VPC | `string` | `"10.0.0.0/16"` | no |
| `public_subnet_count` | Number of public subnets to create (`0` to `8`, distributed across available AZs) | `number` | `2` | no |
| `private_subnet_count` | Number of private subnets to create (`0` to `8`, distributed across available AZs) | `number` | `1` | no |
| `enable_nat_gateway` | Whether to provision a NAT Gateway and Elastic IP for private subnet outbound internet access | `bool` | `false` | no |
| `tags` | Tags to attach to all VPC resources | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `vpc_id` | The ID of the VPC |
| `public_subnet_ids` | IDs of the public subnets |
| `private_subnet_ids` | IDs of the private subnets |
| `public_nacl_id` | ID of the Public Network ACL |
| `private_nacl_id` | ID of the Private Network ACL |
| `baseline_security_group_id` | ID of the baseline security group for internal communication |
| `default_security_group_id` | ID of the locked-down default security group |
| `nat_gateway_id` | ID of the NAT Gateway (`null` when `enable_nat_gateway` is `false`) |
| `nat_public_ip` | Public Elastic IP address of the NAT Gateway (`null` when `enable_nat_gateway` is `false`) |
| `public_route_table_id` | ID of the public route table |
| `private_route_table_id` | ID of the private route table (useful for attaching custom NAT routes such as `fck-nat`) |
