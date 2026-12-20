# AWS RDS Terraform Module (`components/rds`)

Creates an encrypted AWS RDS DB instance (`gp3` storage) along with a dedicated DB subnet group and VPC security group configured for TCP ingress on the specified database port.

---

## Features

- **Encrypted GP3 RDS Instance (`aws_db_instance`)**:
  - Provisions a managed RDS instance with `storage_type = "gp3"` and `storage_encrypted = true` enabled by default
  - Configurable engine (`postgres` by default), `engine_version`, `instance_class`, `allocated_storage`, initial `database_name`, credentials, and `skip_final_snapshot`
- **Dedicated DB Subnet Group (`aws_db_subnet_group`)**:
  - Groups the provided `subnet_ids` under `${var.db_name}-subnet-group`
- **Dedicated Security Group (`aws_security_group`)**:
  - Creates `${var.db_name}-db-sg` in `vpc_id` allowing TCP ingress on `var.port` from `var.allowed_cidr_blocks`
- **Consistent Tagging**:
  - Applies `tags` across the DB instance, DB subnet group, and security group

---

## Usage Examples

### 1. Minimal PostgreSQL Instance (Using Module Defaults)

```hcl
module "app_db" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/rds?ref=main"

  vpc_id     = "vpc-0123456789abcdef0"
  subnet_ids = ["subnet-01111111111111111", "subnet-02222222222222222"]
  password   = var.db_password

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Custom Production MySQL Instance

```hcl
module "orders_mysql" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/rds?ref=main"

  db_name             = "orders-prod-db"
  database_name       = "orders"
  vpc_id              = "vpc-0123456789abcdef0"
  subnet_ids          = ["subnet-01111111111111111", "subnet-02222222222222222"]
  engine              = "mysql"
  engine_version      = "8.0"
  instance_class      = "db.t3.small"
  allocated_storage   = 50
  port                = 3306
  username            = "orders_admin"
  password            = var.orders_db_password
  allowed_cidr_blocks = ["10.20.0.0/16"]
  skip_final_snapshot = false

  tags = {
    Environment = "prod"
    Service     = "orders"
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
| `db_name` | Identifier name for the database instance and associated resources | `string` | `"appdb-instance"` | no |
| `database_name` | Name of the initial database created on the RDS instance | `string` | `"appdb"` | no |
| `vpc_id` | ID of the VPC where the database security group is created | `string` | n/a | yes |
| `subnet_ids` | List of subnet IDs for the DB subnet group | `list(string)` | n/a | yes |
| `engine` | Database engine type | `string` | `"postgres"` | no |
| `engine_version` | Database engine version | `string` | `"15.4"` | no |
| `instance_class` | RDS instance class | `string` | `"db.t3.micro"` | no |
| `allocated_storage` | Allocated storage size in GiB | `number` | `20` | no |
| `port` | TCP port allowed in the database security group ingress rule | `number` | `5432` | no |
| `username` | Master username for the database instance | `string` | `"dbadmin"` | no |
| `password` | Master password for the database instance (sensitive) | `string` | n/a | yes |
| `allowed_cidr_blocks` | List of CIDR blocks allowed to access the database port | `list(string)` | `["10.0.0.0/16"]` | no |
| `skip_final_snapshot` | Whether to skip creating a final DB snapshot when destroying the instance | `bool` | `true` | no |
| `tags` | Tags to apply to the DB instance, subnet group, and security group | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `endpoint` | Connection endpoint of the RDS DB instance |
| `db_name` | Name of the initial database created on the RDS instance |
