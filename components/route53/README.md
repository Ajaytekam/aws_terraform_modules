# AWS Route 53 Record Terraform Module (`components/route53`)

Creates a standard AWS Route 53 DNS record (`aws_route53_record`) in an existing hosted zone with configurable record type, TTL, and record values.

---

## Features

- **Route 53 DNS Record Management**: Creates an `aws_route53_record` resource in a target hosted zone (`zone_id`).
- **Configurable Record Type & TTL**: Defaults to an `A` record (`record_type = "A"`) with a 300-second TTL (`ttl = 300`), and supports other standard record types such as `CNAME` or `TXT`.
- **FQDN Output**: Exposes the resulting `record_fqdn` attribute from the created Route 53 record.

---

## Usage Examples

### 1. Basic A Record (Using Defaults)

```hcl
module "app_a_record" {
  source      = "github.com/Ajaytekam/aws_terraform_modules//components/route53?ref=main"
  zone_id     = "Z0123456789ABCDEFGHIJ"
  record_name = "app.example.com"
  records     = ["203.0.113.10"]
}
```

### 2. CNAME Record with Custom TTL

```hcl
module "www_cname_record" {
  source      = "github.com/Ajaytekam/aws_terraform_modules//components/route53?ref=main"
  zone_id     = "Z0123456789ABCDEFGHIJ"
  record_name = "www.example.com"
  record_type = "CNAME"
  ttl         = 60
  records     = ["app.example.com"]
}
```

### 3. TXT Verification Record

```hcl
module "domain_verification_txt" {
  source      = "github.com/Ajaytekam/aws_terraform_modules//components/route53?ref=main"
  zone_id     = "Z0123456789ABCDEFGHIJ"
  record_name = "_verify.example.com"
  record_type = "TXT"
  ttl         = 600
  records     = ["verification-token=1234567890abcdef"]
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
| `zone_id` | ID of the Route 53 hosted zone in which to create the record | `string` | n/a | yes |
| `record_name` | Name of the DNS record to create | `string` | n/a | yes |
| `record_type` | DNS record type (e.g., `A`, `CNAME`, `TXT`) | `string` | `"A"` | no |
| `ttl` | Time-to-live (TTL) of the record in seconds | `number` | `300` | no |
| `records` | List of string values for the DNS record | `list(string)` | n/a | yes |

---

## Outputs

| Name | Description |
| :--- | :--- |
| `record_fqdn` | FQDN built using the zone domain and record name |
