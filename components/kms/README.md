# AWS KMS Key Terraform Module (`components/kms`)

Creates a customer-managed AWS KMS symmetric encryption key with automatic annual key rotation enabled, an IAM-delegated default key policy for the current AWS account, and a KMS key alias.

---

## Features

- **Customer-Managed KMS Key (`aws_kms_key`)**:
  - Automatic annual key rotation enabled (`enable_key_rotation = true`)
  - Configurable key description and pending deletion window (`deletion_window_in_days`)
  - Optional resource tagging via `tags`
- **IAM-Delegated Key Policy**:
  - Automatically resolves the current AWS account via `aws_caller_identity` and attaches a key policy granting `kms:*` permissions to the account root (`arn:aws:iam::<account_id>:root`) so access can be managed via IAM policies
- **KMS Key Alias (`aws_kms_alias`)**:
  - Creates a friendly alias formatted as `alias/<alias_name>` pointing to the created KMS key

---

## Usage Examples

### 1. Basic KMS Key with Default Settings

```hcl
module "app_kms_key" {
  source     = "github.com/Ajaytekam/aws_terraform_modules//components/kms?ref=main"
  alias_name = "app-data-key"
}
```

### 2. KMS Key with Custom Description, Deletion Window, and Tags

```hcl
module "s3_encryption_key" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/kms?ref=main"
  alias_name              = "prod-s3-encryption"
  description             = "Customer managed KMS key for production S3 buckets"
  deletion_window_in_days = 14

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
| `alias_name` | Alias name (e.g. `app-data-key`) | `string` | n/a | yes |
| `description` | Description of the KMS key | `string` | `"Customer managed KMS key"` | no |
| `deletion_window_in_days` | Waiting period in days before the KMS key is deleted after destruction | `number` | `30` | no |
| `tags` | Tags to attach to the KMS key | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `key_arn` | ARN of the created KMS key |
| `key_id` | ID of the created KMS key |
| `alias_arn` | ARN of the created KMS key alias |
