# AWS SNS Topic Terraform Module (`components/sns`)

Creates an AWS SNS topic with KMS encryption (defaulting to the AWS-managed SNS key `alias/aws/sns`), resource tags, and optional topic subscriptions.

---

## Features

- **Encrypted SNS Topic**: Provisions an `aws_sns_topic` with configurable `kms_key_id` (defaults to `alias/aws/sns`) and `tags`.
- **Optional Subscriptions**: Creates `aws_sns_topic_subscription` resources from a map of `subscriptions`, each specifying a `protocol` (e.g., `email`, `sqs`, `lambda`, `https`) and `endpoint`.

---

## Usage Examples

### 1. Basic SNS Topic with Email & SQS Subscriptions

```hcl
module "alerts_topic" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/sns?ref=main"
  name   = "app-alerts-topic"

  subscriptions = {
    ops_email = {
      protocol = "email"
      endpoint = "ops@example.com"
    }
    worker_queue = {
      protocol = "sqs"
      endpoint = "arn:aws:sqs:us-east-1:123456789012:alerts-queue"
    }
  }

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
  }
}
```

### 2. SNS Topic with Custom KMS Key & Lambda Subscription

```hcl
module "events_topic" {
  source     = "github.com/Ajaytekam/aws_terraform_modules//components/sns?ref=main"
  name       = "order-events-topic"
  kms_key_id = "arn:aws:kms:us-east-1:123456789012:key/1234abcd-12ab-34cd-56ef-1234567890ab"

  subscriptions = {
    processor = {
      protocol = "lambda"
      endpoint = "arn:aws:lambda:us-east-1:123456789012:function:order-processor"
    }
  }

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
| `name` | Name of the SNS topic to create | `string` | n/a | yes |
| `kms_key_id` | KMS key ID or alias used for topic encryption | `string` | `"alias/aws/sns"` | no |
| `subscriptions` | Map of subscriptions (`protocol` and `endpoint`) | `map(object({ protocol = string, endpoint = string }))` | `{}` | no |
| `tags` | Tags to attach to the SNS topic | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `topic_arn` | ARN of the created SNS topic |
| `topic_name` | Name of the created SNS topic |
