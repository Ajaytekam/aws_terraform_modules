# AWS SQS Terraform Module (`components/sqs`)

Creates an Amazon SQS standard queue with long polling, server-side encryption (SQS-managed or AWS KMS), and an optional automatically wired Dead-Letter Queue (DLQ).

---

## Features

- **Standard SQS Queue**:
  - Configurable `visibility_timeout_seconds`, `message_retention_seconds`, and `delay_seconds`
  - Long polling enabled by default (`receive_wait_time_seconds = 20`)
- **Automatic Dead-Letter Queue (DLQ)**:
  - Enabled by default (`enable_dlq = true`), creating `<name>-dlq` with 14-day message retention (`1209600` seconds) and SQS-managed SSE
  - Automatically configures `redrive_policy` on the main queue with `max_receive_count`
- **Encryption at Rest**:
  - Uses SQS-managed server-side encryption (`sqs_managed_sse_enabled = true`) by default when `kms_master_key_id` is `null`
  - Supports custom AWS KMS CMKs via `kms_master_key_id`
- **Resource Tagging**:
  - Applies `tags` consistently to both the main queue and the DLQ

---

## Usage Examples

### 1. Basic Queue with Default DLQ & Long Polling

```hcl
module "orders_queue" {
  source = "github.com/Ajaytekam/aws_terraform_modules//components/sqs?ref=main"
  name   = "orders-processing-queue"

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. KMS-Encrypted Queue with Custom Timing & Redrive Count

```hcl
module "payments_queue" {
  source                     = "github.com/Ajaytekam/aws_terraform_modules//components/sqs?ref=main"
  name                       = "payments-events-queue"
  visibility_timeout_seconds = 60
  message_retention_seconds  = 604800
  delay_seconds              = 5
  receive_wait_time_seconds  = 20
  kms_master_key_id          = "alias/aws/sqs"
  max_receive_count          = 3

  tags = {
    Environment = "prod"
  }
}
```

### 3. Queue Without a Dead-Letter Queue

```hcl
module "notifications_queue" {
  source     = "github.com/Ajaytekam/aws_terraform_modules//components/sqs?ref=main"
  name       = "notifications-queue"
  enable_dlq = false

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
| `name` | Name of the SQS queue (the DLQ is named `<name>-dlq` when enabled) | `string` | n/a | yes |
| `visibility_timeout_seconds` | Visibility timeout for the main queue in seconds | `number` | `30` | no |
| `message_retention_seconds` | Number of seconds Amazon SQS retains a message on the main queue (default: 4 days) | `number` | `345600` | no |
| `delay_seconds` | Time in seconds that delivery of all messages in the queue is delayed | `number` | `0` | no |
| `receive_wait_time_seconds` | Time in seconds for which a `ReceiveMessage` call waits for a message (long polling) | `number` | `20` | no |
| `kms_master_key_id` | KMS key ID or alias for queue encryption (uses SQS-managed SSE when `null`) | `string` | `null` | no |
| `enable_dlq` | Whether to create a Dead-Letter Queue and attach a `redrive_policy` | `bool` | `true` | no |
| `max_receive_count` | Maximum number of receives before a message is sent to the DLQ | `number` | `5` | no |
| `tags` | Tags to attach to the main queue and DLQ | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `queue_url` | URL of the created SQS queue |
| `queue_arn` | ARN of the created SQS queue |
| `dlq_url` | URL of the Dead-Letter Queue (`null` if `enable_dlq` is `false`) |
| `dlq_arn` | ARN of the Dead-Letter Queue (`null` if `enable_dlq` is `false`) |
