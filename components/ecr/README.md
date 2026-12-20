# AWS ECR Repository Terraform Module (`components/ecr`)

Creates an AWS Elastic Container Registry (ECR) repository (`aws_ecr_repository`) with configurable image tag mutability, automatic image scanning on push enabled, AES256 encryption, and resource tagging.

---

## Features

- **ECR Repository Creation**: Provisions an `aws_ecr_repository` with the specified `repository_name`.
- **Configurable Image Tag Mutability**: Controls whether image tags can be overwritten via `mutability` (defaults to `"MUTABLE"`, can be set to `"IMMUTABLE"`).
- **Image Scanning on Push**: Automatically enables `scan_on_push = true` in `image_scanning_configuration`.
- **Server-Side Encryption**: Configures `AES256` encryption in `encryption_configuration`.
- **Resource Tagging**: Supports custom key-value tags via `tags`.

---

## Usage Examples

### 1. Basic ECR Repository (Mutable Tags)

```hcl
module "app_ecr" {
  source          = "github.com/Ajaytekam/aws_terraform_modules//components/ecr?ref=main"
  repository_name = "my-app-service"

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Production ECR Repository with Immutable Image Tags

```hcl
module "prod_ecr" {
  source          = "github.com/Ajaytekam/aws_terraform_modules//components/ecr?ref=main"
  repository_name = "order-processor"
  mutability      = "IMMUTABLE"

  tags = {
    Environment = "prod"
    Service     = "order-processor"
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
| `repository_name` | Name of the ECR repository to create | `string` | n/a | yes |
| `mutability` | Image tag mutability setting for the repository (`MUTABLE` or `IMMUTABLE`) | `string` | `"MUTABLE"` | no |
| `tags` | Tags to attach to the ECR repository | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `repository_url` | URL of the created ECR repository |
| `repository_arn` | ARN of the created ECR repository |
