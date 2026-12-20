# AWS Amplify Terraform Module (`components/amplify`)

Creates an AWS Amplify application connected to a Git repository with a default frontend build specification and an associated Amplify branch.

---

## Features

- **AWS Amplify App (`aws_amplify_app`)**:
  - Connects to a source repository via `repository_url` and `github_token`
  - Configures a built-in frontend `build_spec` (`npm ci`, `npm run build`, `dist` artifact base directory, and `node_modules/**/*` cache)
  - Supports resource tagging via `tags`
- **Amplify Branch (`aws_amplify_branch`)**:
  - Provisions a deployment branch for the Amplify app (defaults to `main` via `branch_name`)

---

## Usage Examples

### 1. Basic Amplify App with Default `main` Branch

```hcl
module "amplify_app" {
  source         = "github.com/Ajaytekam/aws_terraform_modules//components/amplify?ref=main"
  app_name       = "my-frontend-app"
  repository_url = "https://github.com/my-org/my-frontend-app"
  github_token   = var.github_token

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Amplify App Targeting a Custom Branch

```hcl
module "amplify_staging" {
  source         = "github.com/Ajaytekam/aws_terraform_modules//components/amplify?ref=main"
  app_name       = "my-frontend-app-staging"
  repository_url = "https://github.com/my-org/my-frontend-app"
  github_token   = var.github_token
  branch_name    = "staging"

  tags = {
    Environment = "staging"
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
| `app_name` | Name of the AWS Amplify application | `string` | n/a | yes |
| `repository_url` | URL of the source code repository for the Amplify app | `string` | n/a | yes |
| `github_token` | Sensitive personal access token used to authenticate with the repository | `string` | n/a | yes |
| `branch_name` | Name of the Amplify branch to create | `string` | `"main"` | no |
| `tags` | Tags to attach to the AWS Amplify application | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `app_id` | Unique ID of the created AWS Amplify application |
| `default_domain` | Default domain assigned to the AWS Amplify application |
