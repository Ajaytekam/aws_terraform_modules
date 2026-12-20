# AWS IAM User Terraform Module (`components/iam_user`)

Creates one or more AWS IAM Users (`aws_iam_user`) from a list of usernames with `path = "/"`, `force_destroy = true`, and configurable resource tags.

---

## Features

- **Bulk IAM User Creation**: Provisions an `aws_iam_user` resource for each username in `usernames` using `for_each`.
- **Clean Teardown (`force_destroy = true`)**: Allows Terraform to delete IAM users even if access keys, login profiles, or certificates exist.
- **Resource Tagging**: Applies custom `tags` consistently across all created IAM users.

---

## Usage Examples

### 1. Create Multiple IAM Users with Tags

```hcl
module "iam_users" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/iam_user?ref=main"

  usernames = [
    "alice",
    "bob",
    "ci-deployer"
  ]

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Minimal IAM User Creation

```hcl
module "service_user" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/iam_user?ref=main"

  usernames = ["automation-user"]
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
| `usernames` | List of IAM usernames to create | `list(string)` | n/a | yes |
| `tags` | Tags to attach to IAM users | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `user_names` | List of created IAM user names |
| `user_arns` | Map of username to ARN |
