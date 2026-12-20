output "instance_id" {
  description = "The ID of the EC2 instance"
  value       = aws_instance.this.id
}

output "security_group_id" {
  description = "The ID of the security group created by this module"
  value       = aws_security_group.this.id
}

output "security_group_ids" {
  description = "All security group IDs attached to the EC2 instance"
  value       = aws_instance.this.vpc_security_group_ids
}

output "private_ip" {
  description = "The private IP address of the EC2 instance"
  value       = aws_instance.this.private_ip
}

output "public_ip" {
  description = "The public IP address of the EC2 instance"
  value       = aws_instance.this.public_ip
}

output "key_name" {
  description = "The name of the key pair attached to the instance"
  value       = local.key_name
}

output "private_key_pem" {
  description = "The generated private key in PEM format (only available when create_key_pair = true)"
  value       = try(tls_private_key.this[0].private_key_pem, null)
  sensitive   = true
}

output "private_key_openssh" {
  description = "The generated private key in OpenSSH format (only available when create_key_pair = true)"
  value       = try(tls_private_key.this[0].private_key_openssh, null)
  sensitive   = true
}

output "ami_id" {
  description = "The AMI ID used for the EC2 instance"
  value       = local.ami_id
}

output "ami_architecture" {
  description = "The architecture of the selected AMI"
  value       = local.arch_normalized
}

output "iam_instance_profile" {
  description = "The IAM instance profile name attached to the instance"
  value       = local.instance_profile
}

output "iam_role_name" {
  description = "The IAM role name associated with the instance (created or assigned via iam_role_name)"
  value       = local.resolved_role_name
}

output "iam_role_arn" {
  description = "The ARN of the IAM role created by this module (null if an external role or instance profile was provided)"
  value       = try(aws_iam_role.this[0].arn, null)
}

output "ssm_vpc_endpoint_ids" {
  description = "Map of created SSM VPC Endpoint names to IDs (when enable_ssm_private = true)"
  value       = { for k, v in aws_vpc_endpoint.ssm : k => v.id }
}
