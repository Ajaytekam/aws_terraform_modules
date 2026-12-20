# AWS IAM Role Terraform Module (`components/iam_role`)

Creates an AWS IAM Role with flexible trust policy configuration (AWS service principals, cross-account AWS principals with optional External ID / MFA, federated principals, or raw JSON), managed and inline policy attachments, and an optional EC2 Instance Profile.

---

## Features

- **Flexible Trust Policies**:
  - **Service Roles** via `trusted_role_services` (e.g., `ec2.amazonaws.com`, `lambda.amazonaws.com`, `ecs-tasks.amazonaws.com`)
  - **Cross-Account / IAM Principals** via `trusted_role_arns` with built-in `external_id` and `require_mfa` support
  - **Federated Principals** via `trusted_federated_arns`
  - **Custom Trust Statements or Raw JSON** via `trust_statements` or `assume_role_policy_json`
- **Flexible Permissions**:
  - Attach AWS or customer managed policies via `policy_arns`
  - Attach multiple named inline policies via `inline_policies`
  - Attach a single inline JSON policy via `custom_role_policy_json`
  - Define inline permissions declaratively via `inline_policy_statements`
- **Optional EC2 Instance Profile**:
  - Set `create_instance_profile = true` to create and output an `aws_iam_instance_profile` automatically.

---

## Usage Examples

### 1. EC2 Service Role with Instance Profile & Managed Policies

```hcl
module "ec2_app_role" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/iam_role?ref=main"
  role_name               = "ec2-app-role"
  role_description        = "IAM role for application EC2 instances"
  trusted_role_services   = ["ec2.amazonaws.com"]
  create_instance_profile = true

  policy_arns = [
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
    "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"
  ]

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Lambda Execution Role with Declarative Inline Policy

```hcl
module "lambda_role" {
  source                = "github.com/Ajaytekam/aws_terraform_modules//components/iam_role?ref=main"
  role_name             = "order-processor-lambda-role"
  trusted_role_services = ["lambda.amazonaws.com"]

  policy_arns = [
    "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
  ]

  inline_policy_statements = [
    {
      sid       = "AllowDynamoDBReadWrite"
      effect    = "Allow"
      actions   = ["dynamodb:GetItem", "dynamodb:PutItem", "dynamodb:UpdateItem"]
      resources = ["arn:aws:dynamodb:us-east-1:123456789012:table/orders"]
    }
  ]

  tags = {
    Environment = "prod"
  }
}
```

### 3. Cross-Account Assume Role with External ID & MFA

```hcl
module "cross_account_readonly" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/iam_role?ref=main"
  role_name         = "partner-readonly-role"
  trusted_role_arns = ["arn:aws:iam::987654321098:root"]
  external_id       = "unique-partner-external-id"
  require_mfa       = true

  policy_arns = [
    "arn:aws:iam::aws:policy/ReadOnlyAccess"
  ]
}
```

### 4. Custom Trust Policy JSON & Multiple Inline Policies

```hcl
module "custom_role" {
  source                  = "github.com/Ajaytekam/aws_terraform_modules//components/iam_role?ref=main"
  role_name               = "custom-service-role"
  assume_role_policy_json = data.aws_iam_policy_document.custom_trust.json

  inline_policies = {
    s3_access  = data.aws_iam_policy_document.s3_policy.json
    kms_access = data.aws_iam_policy_document.kms_policy.json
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
| `role_name` | Name of the IAM role to create | `string` | n/a | yes |
| `role_description` | Description of the IAM role | `string` | `"IAM role managed by Terraform"` | no |
| `path` | Path to the IAM role | `string` | `"/"` | no |
| `max_session_duration` | Maximum session duration in seconds (`3600` to `43200`) | `number` | `3600` | no |
| `permissions_boundary` | ARN of the policy used as permissions boundary | `string` | `null` | no |
| `force_detach_policies` | Force detaching policies before destroying the role | `bool` | `false` | no |
| `assume_role_policy_json` | Raw JSON trust policy (overrides generated trust policy inputs) | `string` | `null` | no |
| `trusted_role_services` | List of AWS service principals (e.g., `["ec2.amazonaws.com"]`) | `list(string)` | `[]` | no |
| `trusted_role_arns` | List of AWS IAM principal ARNs allowed to assume the role | `list(string)` | `[]` | no |
| `trusted_federated_arns` | List of federated identity provider ARNs | `list(string)` | `[]` | no |
| `trusted_assume_role_actions` | STS actions for service and AWS principals | `list(string)` | `["sts:AssumeRole"]` | no |
| `trusted_federated_actions` | STS actions for federated principals | `list(string)` | `["sts:AssumeRoleWithWebIdentity"]` | no |
| `external_id` | Optional `sts:ExternalId` condition for `trusted_role_arns` | `string` | `null` | no |
| `require_mfa` | Require MFA (`aws:MultiFactorAuthPresent = true`) for `trusted_role_arns` | `bool` | `false` | no |
| `assume_role_conditions` | Optional list of condition blocks for generated trust statements | `list(object)` | `[]` | no |
| `trust_statements` | Optional custom trust policy statements | `list(object)` | `[]` | no |
| `policy_arns` | List of managed IAM policy ARNs to attach | `list(string)` | `[]` | no |
| `inline_policies` | Map of inline policy name to policy JSON | `map(string)` | `{}` | no |
| `custom_role_policy_json` | Optional single inline policy JSON (`<role_name>-inline-policy`) | `string` | `null` | no |
| `inline_policy_statements` | List of declarative IAM policy statements for an inline policy | `list(object)` | `[]` | no |
| `create_instance_profile` | Create an EC2 IAM instance profile for this role | `bool` | `false` | no |
| `instance_profile_name` | Custom name for the IAM instance profile | `string` | `null` | no |
| `tags` | Tags to attach to the IAM role and instance profile | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `role_arn` | ARN of the created IAM role |
| `role_name` | Name of the created IAM role |
| `role_id` | ID of the created IAM role |
| `role_unique_id` | Stable and unique ID of the IAM role |
| `instance_profile_arn` | ARN of the IAM instance profile (`null` if not created) |
| `instance_profile_name` | Name of the IAM instance profile (`null` if not created) |
