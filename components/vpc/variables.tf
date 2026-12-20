variable "name" {
  description = "Prefix name for the VPC resources"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_count" {
  description = "Number of public subnets to create (0 to 8, distributed across available AZs)"
  type        = number
  default     = 2

  validation {
    condition     = var.public_subnet_count >= 0 && var.public_subnet_count <= 8 && floor(var.public_subnet_count) == var.public_subnet_count
    error_message = "public_subnet_count must be an integer between 0 and 8."
  }
}

variable "private_subnet_count" {
  description = "Number of private subnets to create (0 to 8, distributed across available AZs)"
  type        = number
  default     = 1

  validation {
    condition     = var.private_subnet_count >= 0 && var.private_subnet_count <= 8 && floor(var.private_subnet_count) == var.private_subnet_count
    error_message = "private_subnet_count must be an integer between 0 and 8."
  }
}

variable "enable_nat_gateway" {
  description = "Whether to provision a NAT Gateway and Elastic IP for private subnet outbound internet access"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags to attach to all VPC resources"
  type        = map(string)
  default     = {}
}
