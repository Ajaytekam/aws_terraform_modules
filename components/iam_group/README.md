# AWS IAM Group Terraform Module (`components/iam_group`)

Creates an AWS IAM Group (at path `/`), attaches managed IAM policies, and assigns IAM user memberships to the group.

---

## Features

- **IAM Group Creation**: Creates an `aws_iam_group` resource with the specified `group_name` at path `/`.
- **Managed Policy Attachments**: Attaches one or more IAM policy ARNs to the group via `aws_iam_group_policy_attachment` using `policy_arns`.
- **User Group Membership**: Assigns existing IAM users to the group via `aws_iam_user_group_membership` using `members`.

---

## Usage Examples

### 1. Basic IAM Group with Managed Policies

```hcl
module "developers_group" {
  source     = "github.com/Ajaytekam/aws_terraform_modules//components/iam_group?ref=main"
  group_name = "developers"

  policy_arns = [
    "arn:aws:iam::aws:policy/ReadOnlyAccess"
  ]
}
```

### 2. IAM Group with Multiple Policies and Members

```hcl
module "platform_admins" {
  source     = "github.com/Ajaytekam/aws_terraform_modules//components/iam_group?ref=main"
  group_name = "platform-admins"

  policy_arns = [
    "arn:aws:iam::aws:policy/AdministratorAccess",
    "arn:aws:iam::aws:policy/IAMUserChangePassword"
  ]

  members = [
    "alice",
    "bob"
  ]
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
| `group_name` | Name of the IAM group | `string` | n/a | yes |
| `policy_arns` | List of policy ARNs to attach to the group | `list(string)` | `[]` | no |
| `members` | List of IAM usernames to add to this group | `list(string)` | `[]` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `group_name` | Name of the created IAM group |
| `group_arn` | ARN of the created IAM group |
