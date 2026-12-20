# AWS IAM OIDC (GitHub Actions) Terraform Module (`components/iam_oidc`)

Creates (or automatically reuses) an AWS IAM OpenID Connect (OIDC) Identity Provider for GitHub Actions and an IAM Role with a scoped `AssumeRoleWithWebIdentity` trust policy, managed policy attachments, and an optional inline policy.

---

## Features

- **Idempotent GitHub OIDC Provider Management**:
  - Automatically checks if `token.actions.githubusercontent.com` already exists in the target AWS account (`check_existing_provider = true`) using `check_provider.py` (`boto3` with `aws` CLI fallback) and reuses it without error
  - Dynamically retrieves GitHub's TLS certificate SHA-1 thumbprint via `tls_certificate` when creating the OIDC provider (`https://token.actions.githubusercontent.com`, audience `sts.amazonaws.com`)
  - Supports skipping provider creation (`create_oidc_provider = false`) and optionally supplying `existing_oidc_provider_arn`
- **Scoped GitHub Actions Trust Policy**:
  - Generates `token.actions.githubusercontent.com:sub` `StringLike` conditions from `repository` (`owner/repo`) and `branches` (including `*` for all branches)
  - Supports exact override via `sub_patterns` for custom `sub` claim patterns
  - Enforces `token.actions.githubusercontent.com:aud = "sts.amazonaws.com"`
- **Role Permissions & Configuration**:
  - Attach AWS or customer managed policies via `policy_arns`
  - Attach an optional custom inline JSON policy via `custom_role_policy_json` (`<role_name>-inline-policy`)
  - Configure `max_session_duration`, `role_description`, and `tags`

---

## Usage Examples

### 1. GitHub Actions Deploy Role for `main` Branch (Auto-Detect Existing OIDC Provider)

```hcl
module "github_oidc" {
  source     = "github.com/Ajaytekam/aws_terraform_modules//components/iam_oidc?ref=main"
  role_name  = "github-actions-deploy-role"
  repository = "Ajaytekam/aws_terraform_modules"
  branches   = ["main"]

  policy_arns = [
    "arn:aws:iam::aws:policy/ReadOnlyAccess"
  ]

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Reuse an Existing OIDC Provider Across Multiple Branches with Custom Inline Policy

```hcl
module "github_oidc_ci" {
  source                     = "github.com/Ajaytekam/aws_terraform_modules//components/iam_oidc?ref=main"
  create_oidc_provider       = false
  existing_oidc_provider_arn = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"
  role_name                  = "github-actions-ci-role"
  role_description           = "CI role assumed by GitHub Actions workflows"
  repository                 = "my-org/my-service"
  branches                   = ["main", "develop"]
  max_session_duration       = 7200

  custom_role_policy_json = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject", "s3:PutObject"]
        Resource = ["arn:aws:s3:::my-ci-artifacts-bucket/*"]
      }
    ]
  })
}
```

### 3. Custom `sub` Claim Patterns

```hcl
module "github_oidc_custom_sub" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/iam_oidc?ref=main"
  check_existing_provider = true
  role_name               = "github-actions-env-role"

  sub_patterns = [
    "repo:my-org/my-app:environment:production",
    "repo:my-org/my-app:ref:refs/tags/v*"
  ]

  policy_arns = [
    "arn:aws:iam::aws:policy/AdministratorAccess"
  ]
}
```

---

## Requirements

| Name | Version |
| :--- | :--- |
| terraform | >= 1.5.0 |
| aws | >= 5.0 |
| tls | any (`hashicorp/tls`) |
| external | any (`hashicorp/external`) |
| python3 | >= 3.x (with `boto3` or `aws` CLI, used when `check_existing_provider = true`) |

---

## Inputs

| Name | Description | Type | Default | Required |
| :--- | :--- | :--- | :--- | :---: |
| `create_oidc_provider` | Whether to create the GitHub OIDC provider. Set to `false` if it already exists in your AWS account. | `bool` | `true` | no |
| `check_existing_provider` | Whether to automatically check if the GitHub OIDC provider already exists in AWS IAM before attempting creation. If found, skips provider creation and reuses the existing one without error. | `bool` | `true` | no |
| `existing_oidc_provider_arn` | ARN of an existing GitHub OIDC provider. Used if `create_oidc_provider` is `false` or provider already exists. If omitted, constructed automatically. | `string` | `null` | no |
| `role_name` | Name of the IAM Role for GitHub Actions | `string` | `"github-actions-deploy-role"` | no |
| `role_description` | Description of the IAM Role | `string` | `"IAM role assumed by GitHub Actions via OIDC"` | no |
| `repository` | GitHub repository in `'owner/repo'` format (e.g., `'Ajaytekam/aws_terraform_modules'`) | `string` | `""` | no |
| `branches` | List of branches allowed to assume this role (e.g., `['main', 'develop']` or `['*']` for all branches) | `list(string)` | `["main"]` | no |
| `sub_patterns` | Custom list of exact `sub` claim patterns (e.g., `['repo:Owner@id/Repo@id:*']`). If provided, overrides `repository` and `branches`. | `list(string)` | `[]` | no |
| `policy_arns` | List of IAM Managed Policy ARNs to attach to the role | `list(string)` | `[]` | no |
| `custom_role_policy_json` | Optional inline IAM policy JSON to attach to the role | `string` | `null` | no |
| `max_session_duration` | Maximum session duration in seconds (between `3600` and `43200`) | `number` | `3600` | no |
| `tags` | Tags to attach to the IAM role and OIDC provider | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `role_arn` | ARN of the IAM role for GitHub Actions |
| `role_name` | Name of the IAM role for GitHub Actions |
| `oidc_provider_arn` | ARN of the GitHub OIDC provider (either newly created, reused from existing, or default) |
| `oidc_provider_created` | Whether the OIDC provider was created by this module (`false` if reused or already existed) |
| `oidc_provider_already_existed` | Whether the OIDC provider was detected as already existing in the AWS account |
| `sub_conditions` | The `sub` claim patterns allowed to assume the role |
