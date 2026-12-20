# AWS EventBridge Terraform Module (`components/eventbridge`)

Creates an AWS EventBridge event rule (`aws_cloudwatch_event_rule`) and target (`aws_cloudwatch_event_target`) on either the `default` event bus or an optional custom EventBridge event bus (`aws_cloudwatch_event_bus`).

---

## Features

- **Optional Custom Event Bus**:
  - Uses the AWS `default` event bus by default (`create_custom_bus = false`)
  - Set `create_custom_bus = true` to provision a dedicated `aws_cloudwatch_event_bus` named `bus_name`
- **Event Rule Matching & Scheduling**:
  - Filter events using a JSON `event_pattern` or trigger on a schedule via `schedule_expression` (e.g., `cron(...)` or `rate(...)`)
- **Target Routing & Tagging**:
  - Routes matched events via `aws_cloudwatch_event_target` (`target_id = "<rule_name>-target"`) to `target_arn` (SQS, SNS, Lambda, Step Functions, etc.)
  - Applies `tags` consistently to both the custom event bus (when created) and the event rule

---

## Usage Examples

### 1. Scheduled Cron Rule Targeting a Lambda Function (Default Bus)

```hcl
module "daily_report_schedule" {
  source              = "github.com/Ajaytekam/aws_terraform_modules//components/eventbridge?ref=main"
  rule_name           = "daily-report-trigger"
  rule_description    = "Triggers daily reporting Lambda at 12:00 UTC"
  schedule_expression = "cron(0 12 * * ? *)"
  target_arn          = aws_lambda_function.daily_report.arn

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Custom Event Bus with Event Pattern Routing to SQS

```hcl
module "order_events" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/eventbridge?ref=main"
  create_custom_bus = true
  bus_name          = "orders-event-bus"
  rule_name         = "order-created-rule"
  rule_description  = "Routes OrderCreated events to the fulfillment SQS queue"
  target_arn        = aws_sqs_queue.order_fulfillment.arn

  event_pattern = jsonencode({
    source      = ["com.myapp.orders"]
    detail-type = ["OrderCreated"]
  })

  tags = {
    Environment = "dev"
    Service     = "orders"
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
| `create_custom_bus` | Whether to create a custom EventBridge event bus (`false` uses the `default` bus) | `bool` | `false` | no |
| `bus_name` | Name of the custom EventBridge event bus (used when `create_custom_bus = true`) | `string` | `"app-event-bus"` | no |
| `rule_name` | Name of the EventBridge event rule | `string` | n/a | yes |
| `rule_description` | Description of the EventBridge event rule | `string` | `"Managed by Terraform"` | no |
| `event_pattern` | JSON string defining the event pattern to match | `string` | `null` | no |
| `schedule_expression` | Scheduling expression for the rule (e.g., `"cron(0 12 * * ? *)"`) | `string` | `null` | no |
| `target_arn` | ARN of SQS, SNS, Lambda, or Step Function target | `string` | n/a | yes |
| `tags` | Tags to attach to the custom event bus and event rule | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `bus_name` | Name of the EventBridge event bus (`"default"` or custom bus name) |
| `rule_arn` | ARN of the created EventBridge event rule |
