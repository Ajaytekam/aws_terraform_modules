variable "name" {
  description = "Name prefix for the fck-nat instance and associated resources"
  type        = string
  default     = "fck-nat"
}

variable "vpc_id" {
  description = "ID of the VPC where the fck-nat instance will be deployed"
  type        = string
}

variable "public_subnet_id" {
  description = "ID of the public subnet (with an Internet Gateway route) where the fck-nat instance and ENI will be created"
  type        = string
}

variable "private_subnet_id" {
  description = "Optional single private subnet ID routed through fck-nat (used to scope security group ingress and optionally discover the private route table)"
  type        = string
  default     = null
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs routed through fck-nat (used to scope security group ingress and optionally discover private route tables)"
  type        = list(string)
  default     = []
}

variable "private_route_table_id" {
  description = "Optional single private route table ID to update with a 0.0.0.0/0 route targeting the fck-nat ENI"
  type        = string
  default     = null
}

variable "private_route_table_ids" {
  description = "List of private route table IDs to update with a 0.0.0.0/0 route targeting the fck-nat ENI (recommended when creating VPC and fck-nat in the same apply)"
  type        = list(string)
  default     = []
}

variable "create_private_route" {
  description = "Whether to automatically add the 0.0.0.0/0 route targeting the fck-nat ENI to the private route table(s)"
  type        = bool
  default     = true
}

variable "allowed_cidr_blocks" {
  description = "Explicit CIDR blocks allowed to send traffic through fck-nat. If empty, uses private_subnet_id(s) CIDRs or falls back to the VPC CIDR."
  type        = list(string)
  default     = []
}

variable "architecture" {
  description = "CPU architecture for the fck-nat AMI lookup: 'arm64' or 'x86_64' ('amd64')"
  type        = string
  default     = "arm64"

  validation {
    condition     = contains(["arm64", "x86_64", "amd64"], lower(var.architecture))
    error_message = "architecture must be one of: 'arm64', 'x86_64', or 'amd64'."
  }
}

variable "instance_type" {
  description = "EC2 instance type for fck-nat. Defaults to 't4g.nano' for arm64 and 't3.nano' for x86_64/amd64."
  type        = string
  default     = null
}

variable "ami_id" {
  description = "Optional custom fck-nat AMI ID. If omitted, dynamically fetches the latest official fck-nat Amazon Linux 2023 AMI (owner 568608671756)."
  type        = string
  default     = null
}

variable "allocate_eip" {
  description = "Whether to allocate and associate a new Elastic IP with the fck-nat ENI (ignored if eip_allocation_id is provided)"
  type        = bool
  default     = true
}

variable "eip_allocation_id" {
  description = "Optional existing Elastic IP allocation ID to associate with the fck-nat ENI"
  type        = string
  default     = null
}

variable "enable_ssm" {
  description = "Whether to provision an IAM role and instance profile with AmazonSSMManagedInstanceCore for SSH-less management"
  type        = bool
  default     = true
}

variable "iam_instance_profile" {
  description = "Optional existing IAM instance profile name to attach to the fck-nat instance (overrides enable_ssm)"
  type        = string
  default     = null
}

variable "key_name" {
  description = "Optional EC2 Key Pair name for SSH access"
  type        = string
  default     = null
}

variable "enable_ssh" {
  description = "Whether to open port 22 on the fck-nat security group for ssh_allowed_cidr_blocks"
  type        = bool
  default     = false
}

variable "ssh_allowed_cidr_blocks" {
  description = "CIDR blocks allowed for inbound SSH access when enable_ssh = true"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Tags to attach to all fck-nat resources"
  type        = map(string)
  default     = {}
}
