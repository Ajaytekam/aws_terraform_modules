output "instance_id" {
  description = "The ID of the fck-nat EC2 instance"
  value       = aws_instance.this.id
}

output "network_interface_id" {
  description = "The ID of the fck-nat Elastic Network Interface (with source_dest_check disabled)"
  value       = aws_network_interface.this.id
}

output "security_group_id" {
  description = "The ID of the security group attached to fck-nat"
  value       = aws_security_group.this.id
}

output "public_ip" {
  description = "Public IP address of the fck-nat instance (from Elastic IP if allocated)"
  value       = try(aws_eip.this[0].public_ip, aws_instance.this.public_ip)
}

output "private_ip" {
  description = "Private IP address of the fck-nat ENI in the public subnet"
  value       = aws_network_interface.this.private_ip
}

output "eip_allocation_id" {
  description = "Elastic IP allocation ID associated with fck-nat (null if no EIP is used)"
  value       = local.resolved_eip_alloc_id
}

output "ami_id" {
  description = "The fck-nat AMI ID used for the instance"
  value       = local.resolved_ami_id
}

output "iam_instance_profile" {
  description = "IAM instance profile name attached to fck-nat (null if disabled)"
  value       = local.resolved_instance_prof
}

output "routed_private_table_ids" {
  description = "Private route table IDs updated with a 0.0.0.0/0 route to fck-nat"
  value = concat(
    [for r in aws_route.private_explicit : r.route_table_id],
    [for r in aws_route.private_discovered : r.route_table_id]
  )
}
