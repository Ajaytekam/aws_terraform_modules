# AWS Secrets Manager Terraform Module (`components/secret_manager`)

Creates an AWS Secrets Manager secret (`aws_secretsmanager_secret`) with an optional initial secret string version (`aws_secretsmanager_secret_version`), configurable recovery window, and resource tags.

---

## Features

- **Secrets Manager Secret**: Provisions an `aws_secretsmanager_secret` resource with a custom name, description, and tags.
- **Optional Secret Value**: Conditionally creates an `aws_secretsmanager_secret_version` when `secret_value` (marked `sensitive`) is provided, allowing empty secret shells to be created when `secret_value` is `null`.
- **Configurable Deletion Recovery Window**: Controls secret retention on deletion via `recovery_window_in_days` (defaults to `0` for immediate deletion).

---

## Usage Examples

### 1. Secret Shell Without Initial Value

```hcl
module "app_secret_shell" {
  source      = "github.com/Ajaytekam/aws_terraform_modules//components/secret_manager?ref=main"
  secret_name = "app/prod/api-credentials"
  description = "API credentials populated out-of-band"

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Secret with Initial JSON Value & Recovery Window

```hcl
module "db_credentials" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/secret_manager?ref=main"
  secret_name             = "app/dev/db-password"
  description             = "Database credentials for dev environment"
  recovery_window_in_days = 7

  secret_value = jsonencode({
    username = "app_user"
    password = var.db_password
  })

  tags = {
    Environment = "dev"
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
| `secret_name` | Name of the AWS Secrets Manager secret to create | `string` | n/a | yes |
| `description` | Description of the secret | `string` | `"Managed by Terraform"` | no |
| `secret_value` | Sensitive secret string value; when `null`, no secret version is created | `string` | `null` | no |
| `recovery_window_in_days` | Number of days Secrets Manager waits before permanently deleting the secret (`0` for immediate deletion) | `number` | `0` | no |
| `tags` | Tags to attach to the secret | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `secret_arn` | ARN of the created Secrets Manager secret |
| `secret_name` | Name of the created Secrets Manager secret |
