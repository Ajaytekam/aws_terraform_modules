output "role_arn" {
  description = "ARN of the created IAM role"
  value       = aws_iam_role.this.arn
}

output "role_name" {
  description = "Name of the created IAM role"
  value       = aws_iam_role.this.name
}

output "role_id" {
  description = "ID of the created IAM role"
  value       = aws_iam_role.this.id
}

output "role_unique_id" {
  description = "Stable and unique string identifying the IAM role"
  value       = aws_iam_role.this.unique_id
}

output "instance_profile_arn" {
  description = "ARN of the IAM instance profile (if create_instance_profile = true)"
  value       = try(aws_iam_instance_profile.this[0].arn, null)
}

output "instance_profile_name" {
  description = "Name of the IAM instance profile (if create_instance_profile = true)"
  value       = try(aws_iam_instance_profile.this[0].name, null)
}
