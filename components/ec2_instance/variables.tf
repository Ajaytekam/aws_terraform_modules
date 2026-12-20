variable "name" {
  description = "Name for the EC2 instance and associated resources"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC where the security group is created"
  type        = string
}

variable "subnet_id" {
  description = "Subnet ID where the instance will be launched"
  type        = string
}

variable "ami_id" {
  description = "AMI ID for the EC2 instance. If omitted, the latest Amazon Linux 2023 AMI is dynamically fetched."
  type        = string
  default     = null
}

variable "architecture" {
  description = "CPU architecture for the dynamic AMI lookup: 'x86_64' (amd64) or 'arm64'."
  type        = string
  default     = "x86_64"
  validation {
    condition     = contains(["x86_64", "amd64", "arm64"], lower(var.architecture))
    error_message = "Architecture must be one of: 'x86_64', 'amd64', or 'arm64'."
  }
}

variable "instance_type" {
  description = "EC2 instance size. If omitted, defaults to t4g.micro for arm64 and t3.micro for x86_64/amd64."
  type        = string
  default     = null
}

variable "volume_size" {
  description = "Size of the root EBS volume in GB"
  type        = number
  default     = 20
}

variable "iam_instance_profile" {
  description = "Existing IAM instance profile name to associate with the instance (takes precedence over iam_role_name and module-created roles)"
  type        = string
  default     = null
}

variable "iam_role_name" {
  description = "Name (or ARN) of an existing custom IAM role to assign to the EC2 instance. An instance profile wrapping this role will be created automatically."
  type        = string
  default     = null
}

variable "create_iam_role" {
  description = "Whether to create a new IAM role for this EC2 instance (automatically enabled when iam_role_policy_arns, iam_role_policy_json, or SSM is configured, unless iam_instance_profile or iam_role_name is provided)"
  type        = bool
  default     = false
}

variable "custom_iam_role_name" {
  description = "Optional custom name for the IAM role created by this module"
  type        = string
  default     = null
}

variable "iam_role_policy_arns" {
  description = "List of IAM policy ARNs to attach to the custom IAM role created by this module"
  type        = list(string)
  default     = []
}

variable "iam_role_policy_json" {
  description = "Optional custom inline IAM policy JSON document to attach to the IAM role created by this module"
  type        = string
  default     = null
}

variable "iam_role_permissions_boundary" {
  description = "Optional ARN of the permissions boundary policy to attach to the IAM role created by this module"
  type        = string
  default     = null
}

variable "create_key_pair" {
  description = "Automatically generate a new SSH private/public key pair"
  type        = bool
  default     = false
}

variable "key_name" {
  description = "Name of an existing AWS Key Pair or custom name for the new key"
  type        = string
  default     = null
}

variable "public_key" {
  description = "Existing public key material (e.g. file('~/.ssh/id_rsa.pub')) to import into AWS"
  type        = string
  default     = null
}

variable "user_data" {
  description = "User data script / initialization commands to execute on first boot (can also be a path to a script file)"
  type        = string
  default     = null
}

variable "user_data_file" {
  description = "Path to a start script / user data file to execute on first boot. Supports plain shell scripts or templated scripts."
  type        = string
  default     = null
}

variable "start_script_file" {
  description = "Alias for user_data_file. Path to a start script file to execute on first boot."
  type        = string
  default     = null
}

variable "user_data_vars" {
  description = "Optional map of variables to render into the user data template file"
  type        = map(any)
  default     = {}
}

variable "user_data_replace_on_change" {
  description = "When used in combination with user_data or user_data_file, will recreate the instance if the user data script changes"
  type        = bool
  default     = null
}

variable "enable_ssm_public" {
  description = "Enable AWS Systems Manager (SSM) for instances in public subnets. Automatically provisions IAM instance profile with AmazonSSMManagedInstanceCore."
  type        = bool
  default     = false
}

variable "enable_ssm_private" {
  description = "Enable AWS Systems Manager (SSM) for instances in private subnets. Automatically provisions IAM instance profile and required VPC Interface Endpoints (ssm, ssmmessages, ec2messages) for private connectivity."
  type        = bool
  default     = false
}

variable "create_ssm_endpoints" {
  description = "Whether to create VPC Interface Endpoints when enable_ssm_private is true. Set to false if the VPC already has SSM endpoints."
  type        = bool
  default     = true
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for the SSM VPC Endpoints. If omitted, uses [var.subnet_id]."
  type        = list(string)
  default     = []
}

variable "enable_public_ssh" {
  description = "If true, opens port 22 in both the Security Group and the subnet's Network ACL"
  type        = bool
  default     = false
}

variable "network_acl_id" {
  description = "Network ACL ID of the subnet. If omitted and enable_public_ssh is true, discovered automatically."
  type        = string
  default     = null
}

variable "nacl_ssh_rule_number" {
  description = "Rule number for the SSH ingress rule in the Network ACL"
  type        = number
  default     = 90
}

variable "enable_ssh" {
  description = "Legacy alias for enable_public_ssh. If true, opens port 22 in both Security Group and NACL."
  type        = bool
  default     = null
}

variable "ssh_allowed_cidr_blocks" {
  description = "CIDR blocks allowed for inbound SSH traffic"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "ingress_rules" {
  description = "List of custom ingress rules to add to the EC2 instance security group"
  type = list(object({
    description      = optional(string, "Custom ingress rule")
    from_port        = number
    to_port          = number
    protocol         = optional(string, "tcp")
    cidr_blocks      = optional(list(string), [])
    ipv6_cidr_blocks = optional(list(string), [])
    security_groups  = optional(list(string), [])
    prefix_list_ids  = optional(list(string), [])
    self             = optional(bool, false)
  }))
  default = []
}

variable "egress_rules" {
  description = "List of custom egress rules to add to the EC2 instance security group. When provided and allow_all_egress is null, replaces the default allow-all outbound rule."
  type = list(object({
    description      = optional(string, "Custom egress rule")
    from_port        = number
    to_port          = number
    protocol         = optional(string, "-1")
    cidr_blocks      = optional(list(string), [])
    ipv6_cidr_blocks = optional(list(string), [])
    security_groups  = optional(list(string), [])
    prefix_list_ids  = optional(list(string), [])
    self             = optional(bool, false)
  }))
  default = []
}

variable "allow_all_egress" {
  description = "Whether to include the default allow-all outbound rule (0.0.0.0/0). Defaults to true when egress_rules is empty, or false when custom egress_rules are provided."
  type        = bool
  default     = null
}

variable "additional_security_group_ids" {
  description = "Optional list of existing Security Group IDs to attach to the EC2 instance in addition to the module-created security group"
  type        = list(string)
  default     = []
}

variable "associate_public_ip_address" {
  description = "Whether to associate a public IP address with the instance"
  type        = bool
  default     = null
}

variable "tags" {
  description = "Tags to attach to the instance and security group"
  type        = map(string)
  default     = {}
}
