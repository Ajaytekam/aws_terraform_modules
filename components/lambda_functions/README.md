# AWS Lambda Function Terraform Module (`components/lambda_functions`)

Creates an AWS Lambda function along with a dedicated IAM execution role (`<function_name>-exec-role`) attached to the `AWSLambdaBasicExecutionRole` managed policy.

---

## Features

- **AWS Lambda Function**: Deploys an `aws_lambda_function` from a local deployment package (`filename`) with configurable `runtime`, `handler`, `timeout`, `memory_size`, and `environment_variables`.
- **Automatic IAM Execution Role**: Provisions an `aws_iam_role` (`${var.function_name}-exec-role`) allowing `lambda.amazonaws.com` to assume the role.
- **Basic CloudWatch Logging Permissions**: Automatically attaches the `AWSLambdaBasicExecutionRole` managed policy to the execution role.
- **Resource Tagging**: Applies `tags` consistently to both the Lambda function and its IAM execution role.

---

## Usage Examples

### 1. Basic Node.js Lambda Function (Defaults)

```hcl
module "hello_lambda" {
  source        = "github.com/Ajaytekam/aws_terraform_modules//components/lambda_functions?ref=main"
  function_name = "hello-world"
  filename      = "${path.module}/dist/hello-world.zip"

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. Python Lambda Function with Custom Resources & Environment Variables

```hcl
module "order_processor" {
  source        = "github.com/Ajaytekam/aws_terraform_modules//components/lambda_functions?ref=main"
  function_name = "order-processor"
  runtime       = "python3.12"
  handler       = "app.lambda_handler"
  filename      = "${path.module}/build/order-processor.zip"
  timeout       = 30
  memory_size   = 512

  environment_variables = {
    LOG_LEVEL  = "INFO"
    TABLE_NAME = "orders"
  }

  tags = {
    Environment = "prod"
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
| `function_name` | Name of the Lambda function to create | `string` | n/a | yes |
| `runtime` | Identifier of the function's runtime | `string` | `"nodejs20.x"` | no |
| `handler` | Function entrypoint in your code | `string` | `"index.handler"` | no |
| `filename` | Path to the function's deployment package within the local filesystem | `string` | n/a | yes |
| `timeout` | Amount of time your Lambda function has to run in seconds | `number` | `10` | no |
| `memory_size` | Amount of memory in MB your Lambda function can use at runtime | `number` | `128` | no |
| `environment_variables` | Map of environment variables passed to the Lambda function | `map(string)` | `{}` | no |
| `tags` | Tags to attach to the Lambda function and IAM execution role | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `function_name` | Name of the created Lambda function |
| `function_arn` | ARN of the created Lambda function |
| `role_arn` | ARN of the IAM execution role created for the Lambda function |
