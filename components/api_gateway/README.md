# AWS API Gateway Terraform Module (`components/api_gateway`)

Creates an AWS API Gateway v2 HTTP API along with an auto-deployed `$default` stage.

---

## Features

- **HTTP API (`aws_apigatewayv2_api`)**: Provisions an API Gateway v2 resource configured with `protocol_type = "HTTP"`.
- **Auto-Deployed Default Stage (`aws_apigatewayv2_stage`)**: Automatically creates the `$default` stage with `auto_deploy = true` attached to the API.
- **Resource Tagging**: Applies custom `tags` consistently across both the HTTP API and its `$default` stage.

---

## Usage Examples

### 1. Basic HTTP API Gateway

```hcl
module "http_api" {
  source   = "github.com/Ajaytekam/aws_terraform_modules//components/api_gateway?ref=main"
  api_name = "my-service-http-api"
}
```

### 2. HTTP API Gateway with Environment Tags

```hcl
module "tagged_http_api" {
  source   = "github.com/Ajaytekam/aws_terraform_modules//components/api_gateway?ref=main"
  api_name = "orders-api-prod"

  tags = {
    Environment = "prod"
    ManagedBy   = "Terraform"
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
| `api_name` | Name of the API Gateway HTTP API | `string` | n/a | yes |
| `tags` | Map of tags to assign to the API Gateway API and default stage | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `api_id` | Identifier of the created API Gateway HTTP API |
| `api_endpoint` | URI of the API Gateway HTTP API endpoint |
