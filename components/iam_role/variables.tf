variable "role_name" {
  description = "Name of the IAM role to create"
  type        = string
}

variable "role_description" {
  description = "Description of the IAM role"
  type        = string
  default     = "IAM role managed by Terraform"
}

variable "path" {
  description = "Path to the IAM role"
  type        = string
  default     = "/"
}

variable "max_session_duration" {
  description = "Maximum session duration (in seconds) for the role, between 3600 (1 hour) and 43200 (12 hours)"
  type        = number
  default     = 3600

  validation {
    condition     = var.max_session_duration >= 3600 && var.max_session_duration <= 43200
    error_message = "max_session_duration must be between 3600 and 43200 seconds."
  }
}

variable "permissions_boundary" {
  description = "ARN of the policy that is used to set the permissions boundary for the role"
  type        = string
  default     = null
}

variable "force_detach_policies" {
  description = "Whether to force detaching any policies the role has before destroying it"
  type        = bool
  default     = false
}

# ------------------------------------------------------------------------------
# Trust Policy (Assume Role Policy) Configuration
# ------------------------------------------------------------------------------

variable "assume_role_policy_json" {
  description = "Custom raw JSON assume role (trust) policy. If provided, overrides trusted_role_services, trusted_role_arns, trusted_federated_arns, and trust_statements."
  type        = string
  default     = null
}

variable "trusted_role_services" {
  description = "List of AWS service principals allowed to assume this role (e.g., ['ec2.amazonaws.com', 'lambda.amazonaws.com'])"
  type        = list(string)
  default     = []
}

variable "trusted_role_arns" {
  description = "List of AWS IAM principal ARNs (accounts, users, or roles) allowed to assume this role (e.g., ['arn:aws:iam::123456789012:root'])"
  type        = list(string)
  default     = []
}

variable "trusted_federated_arns" {
  description = "List of Federated identity provider ARNs (OIDC or SAML) allowed to assume this role"
  type        = list(string)
  default     = []
}

variable "trusted_assume_role_actions" {
  description = "STS actions allowed for service and AWS principals in the generated trust policy"
  type        = list(string)
  default     = ["sts:AssumeRole"]
}

variable "trusted_federated_actions" {
  description = "STS actions allowed for federated principals in the generated trust policy"
  type        = list(string)
  default     = ["sts:AssumeRoleWithWebIdentity"]
}

variable "external_id" {
  description = "Optional ExternalId required when AWS principals (trusted_role_arns) assume this role"
  type        = string
  default     = null
}

variable "require_mfa" {
  description = "If true, requires MFA (aws:MultiFactorAuthPresent = true) when AWS principals (trusted_role_arns) assume this role"
  type        = bool
  default     = false
}

variable "assume_role_conditions" {
  description = "Optional list of condition blocks applied to the generated trust policy statements"
  type = list(object({
    test     = string
    variable = string
    values   = list(string)
  }))
  default = []
}

variable "trust_statements" {
  description = "Optional list of custom trust policy statements for advanced scenarios"
  type = list(object({
    sid     = optional(string)
    effect  = optional(string, "Allow")
    actions = optional(list(string), ["sts:AssumeRole"])
    principals = list(object({
      type        = string
      identifiers = list(string)
    }))
    conditions = optional(list(object({
      test     = string
      variable = string
      values   = list(string)
    })), [])
  }))
  default = []
}

# ------------------------------------------------------------------------------
# Permissions & Inline Policies Configuration
# ------------------------------------------------------------------------------

variable "policy_arns" {
  description = "List of AWS managed or customer managed IAM policy ARNs to attach to the role"
  type        = list(string)
  default     = []
}

variable "inline_policies" {
  description = "Map of inline policy names to IAM policy JSON documents to attach to the role"
  type        = map(string)
  default     = {}
}

variable "custom_role_policy_json" {
  description = "Optional single inline IAM policy JSON document to attach to the role as '<role_name>-inline-policy'"
  type        = string
  default     = null
}

variable "inline_policy_statements" {
  description = "Optional list of declarative IAM policy statements to build and attach as an inline policy"
  type = list(object({
    sid       = optional(string)
    effect    = optional(string, "Allow")
    actions   = list(string)
    resources = optional(list(string), ["*"])
    conditions = optional(list(object({
      test     = string
      variable = string
      values   = list(string)
    })), [])
  }))
  default = []
}

# ------------------------------------------------------------------------------
# Optional EC2 Instance Profile
# ------------------------------------------------------------------------------

variable "create_instance_profile" {
  description = "Whether to create an IAM instance profile associated with this role (useful for EC2 service roles)"
  type        = bool
  default     = false
}

variable "instance_profile_name" {
  description = "Optional custom name for the IAM instance profile. Defaults to role_name if omitted."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to attach to the IAM role and instance profile"
  type        = map(string)
  default     = {}
}
