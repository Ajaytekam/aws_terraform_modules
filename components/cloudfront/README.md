# AWS CloudFront Distribution Terraform Module (`components/cloudfront`)

Creates an AWS CloudFront distribution (`aws_cloudfront_distribution`) with IPv6 enabled, `index.html` as the default root object, HTTPS redirection, default CloudFront SSL certificate, and configurable origin and tags.

---

## Features

- **Single Origin Configuration**: Configures a CloudFront origin using `origin_domain_name` and `origin_id`.
- **Default Cache Behavior**:
  - Allows `GET`, `HEAD`, and `OPTIONS` methods and caches `GET` and `HEAD`
  - Redirects HTTP requests to HTTPS (`viewer_protocol_policy = "redirect-to-https"`)
  - Configures TTL defaults (`min_ttl = 0`, `default_ttl = 3600`, `max_ttl = 86400`) without forwarding query strings or cookies
- **Distribution Defaults**:
  - Enables the distribution and IPv6 (`enabled = true`, `is_ipv6_enabled = true`)
  - Sets `default_root_object = "index.html"`
  - Uses the default CloudFront SSL certificate (`cloudfront_default_certificate = true`) with no geo restrictions (`restriction_type = "none"`)
- **Resource Tagging**: Supports custom resource tags via `tags`.

---

## Usage Examples

### 1. Basic CloudFront Distribution for an S3 Bucket Origin

```hcl
module "cloudfront_site" {
  source             = "github.com/Ajaytekam/aws_terraform_modules//components/cloudfront?ref=main"
  origin_domain_name = "my-website-bucket.s3.us-east-1.amazonaws.com"
  origin_id          = "s3-website-origin"

  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}
```

### 2. CloudFront Distribution for a Custom Origin

```hcl
module "cloudfront_app" {
  source             = "github.com/Ajaytekam/aws_terraform_modules//components/cloudfront?ref=main"
  origin_domain_name = "app.example.com"
  origin_id          = "custom-app-origin"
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
| `origin_domain_name` | DNS domain name of the origin (e.g., S3 bucket or custom origin domain) | `string` | n/a | yes |
| `origin_id` | Unique identifier for the CloudFront origin | `string` | n/a | yes |
| `tags` | Tags to attach to the CloudFront distribution | `map(string)` | `{}` | no |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `distribution_id` | ID of the created CloudFront distribution |
| `domain_name` | Domain name corresponding to the CloudFront distribution |
