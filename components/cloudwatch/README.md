# AWS CloudWatch Terraform Module (`components/cloudwatch`)

Creates an AWS CloudWatch Log Group with configurable log retention and tagging, along with an optional CloudWatch Metric Alarm for monitoring high EC2 CPU utilization.

---

## Features

- **CloudWatch Log Group**:
  - Creates an `aws_cloudwatch_log_group` named via `log_group_name`
  - Configurable log retention period via `retention_in_days` (defaults to `30` days)
- **Optional High CPU Metric Alarm**:
  - Set `create_cpu_alarm = true` to create an `aws_cloudwatch_metric_alarm` named `<log_group_name>-high-cpu`
  - Evaluates `AWS/EC2` `CPUUtilization` (`Average` statistic over `300`-second periods for `2` evaluation periods) against a threshold of `>= 80`
- **Consistent Tagging**:
  - Applies `tags` to both the CloudWatch log group and the optional CPU metric alarm.

---

## Usage Examples

### 1. Basic CloudWatch Log Group

```hcl
module "app_logs" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/cloudwatch?ref=main"
  log_group_name    = "/aws/app/backend"
  retention_in_days = 90

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
  }
}
```

### 2. CloudWatch Log Group with High CPU Alarm

```hcl
module "ec2_monitoring" {
  source            = "github.com/Ajaytekam/aws_terraform_modules//components/cloudwatch?ref=main"
  log_group_name    = "/aws/ec2/web-server"
  retention_in_days = 30
  create_cpu_alarm  = true

  tags = {
    Environment = "dev"
    Service     = "web-server"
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
| `log_group_name` | Name of the CloudWatch log group to create | `string` | n/a | yes |
| `retention_in_days` | Number of days to retain log events in the log group | `number` | `30` | no |
| `create_cpu_alarm` | Whether to create an EC2 high CPU utilization metric alarm | `bool` | `false` | no |
| `tags` | Tags to attach to the CloudWatch log group and metric alarm | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `log_group_arn` | ARN of the created CloudWatch log group |
