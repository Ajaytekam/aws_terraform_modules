# AWS IAM Policy Terraform Module (`components/iam_policy`)

Creates a customer-managed AWS IAM Policy from declarative policy statements with optional `sid`, `effect`, `resources`, and dynamic `condition` blocks.

---

## Features

- **Declarative Policy Document**: Builds an `aws_iam_policy_document` dynamically from structured `statements` inputs.
- **Sensible Statement Defaults**: Defaults `effect` to `"Allow"`, `resources` to `["*"]`, and `conditions` to `[]` when omitted.
- **Dynamic Conditions**: Supports one or more `condition` blocks (`test`, `variable`, `values`) per statement.
- **Resource Tagging**: Attaches custom `tags` directly to the created `aws_iam_policy`.

---

## Usage Examples

### 1. Basic S3 Read-Only Policy

```hcl
module "s3_readonly_policy" {
  source             = "github.com/Ajaytekam/aws_terraform_modules//components/iam_policy?ref=main"
  policy_name        = "s3-app-bucket-readonly"
  policy_description = "Read-only access to the application S3 bucket"

  statements = [
    {
      sid     = "AllowS3ListBucket"
      actions = ["s3:ListBucket"]
      resources = [
        "arn:aws:s3:::my-app-bucket"
      ]
    },
    {
      sid     = "AllowS3GetObject"
      actions = ["s3:GetObject"]
      resources = [
        "arn:aws:s3:::my-app-bucket/*"
      ]
    }
  ]

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Policy with Conditional Access & Deny Statement

```hcl
module "restricted_kms_policy" {
  source             = "github.com/Ajaytekam/aws_terraform_modules//components/iam_policy?ref=main"
  policy_name        = "restricted-kms-usage"
  policy_description = "Allow KMS usage via S3 and deny unencrypted transport"

  statements = [
    {
      sid     = "AllowKMSViaS3"
      effect  = "Allow"
      actions = [
        "kms:Encrypt",
        "kms:Decrypt",
        "kms:GenerateDataKey"
      ]
      resources = [
        "arn:aws:kms:us-east-1:123456789012:key/1234abcd-12ab-34cd-56ef-1234567890ab"
      ]
      conditions = [
        {
          test     = "StringEquals"
          variable = "kms:ViaService"
          values   = ["s3.us-east-1.amazonaws.com"]
        }
      ]
    },
    {
      sid       = "DenyInsecureTransport"
      effect    = "Deny"
      actions   = ["s3:*"]
      resources = ["arn:aws:s3:::my-app-bucket/*"]
      conditions = [
        {
          test     = "Bool"
          variable = "aws:SecureTransport"
          values   = ["false"]
        }
      ]
    }
  ]

  tags = {
    Environment = "prod"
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
| `policy_name` | Name of the IAM policy | `string` | n/a | yes |
| `policy_description` | Description of the IAM policy | `string` | `"Managed by Terraform"` | no |
| `statements` | List of statements with optional condition blocks (`sid`, `effect`, `actions`, `resources`, `conditions`) | `list(object)` | n/a | yes |
| `tags` | Tags to attach to the policy | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `policy_arn` | ARN of the created IAM policy |
| `policy_name` | Name of the created IAM policy |
