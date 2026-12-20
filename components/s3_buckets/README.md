# AWS S3 Bucket Terraform Module (`components/s3_buckets`)

Creates an AWS S3 bucket with configurable object versioning, default AES256 server-side encryption, and full public access blocking.

---

## Features

- **S3 Bucket (`aws_s3_bucket`)**: Provisions an S3 bucket with configurable `bucket_name`, `force_destroy`, and `tags`.
- **Versioning (`aws_s3_bucket_versioning`)**: Configures bucket versioning as `Enabled` or `Suspended` via the `versioning` flag (enabled by default).
- **Server-Side Encryption (`aws_s3_bucket_server_side_encryption_configuration`)**: Enforces default bucket encryption using `AES256`.
- **Public Access Block (`aws_s3_bucket_public_access_block`)**: Blocks all public access by setting `block_public_acls`, `block_public_policy`, `ignore_public_acls`, and `restrict_public_buckets` to `true`.

---

## Usage Examples

### 1. Standard S3 Bucket with Versioning & Tags

```hcl
module "app_artifacts_bucket" {
  source      = "github.com/Ajaytekam/aws_terraform_modules//components/s3_buckets?ref=main"
  bucket_name = "my-org-app-artifacts-prod"

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Development Bucket with Versioning Suspended & Force Destroy

```hcl
module "dev_scratch_bucket" {
  source        = "github.com/Ajaytekam/aws_terraform_modules//components/s3_buckets?ref=main"
  bucket_name   = "my-org-scratch-dev"
  versioning    = false
  force_destroy = true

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
| `bucket_name` | Name of the S3 bucket to create | `string` | n/a | yes |
| `versioning` | Enable bucket versioning (`Enabled` when `true`, `Suspended` when `false`) | `bool` | `true` | no |
| `force_destroy` | Allow destroying the bucket even when it contains objects | `bool` | `false` | no |
| `tags` | Map of tags to assign to the S3 bucket | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `bucket_id` | ID (name) of the created S3 bucket |
| `bucket_arn` | ARN of the created S3 bucket |
