terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

locals {
  use_custom_trust_policy = var.assume_role_policy_json != null

  # Build optional cross-account/MFA conditions for AWS principal trust statements
  aws_principal_extra_conditions = concat(
    var.external_id != null ? [{
      test     = "StringEquals"
      variable = "sts:ExternalId"
      values   = [var.external_id]
    }] : [],
    var.require_mfa ? [{
      test     = "Bool"
      variable = "aws:MultiFactorAuthPresent"
      values   = ["true"]
    }] : []
  )

  # Combine declarative trust inputs into unified policy statements
  generated_trust_statements = concat(
    length(var.trusted_role_services) > 0 ? [{
      sid     = "AllowServiceAssumeRole"
      effect  = "Allow"
      actions = var.trusted_assume_role_actions
      principals = [{
        type        = "Service"
        identifiers = var.trusted_role_services
      }]
      conditions = var.assume_role_conditions
    }] : [],
    length(var.trusted_role_arns) > 0 ? [{
      sid     = "AllowAWSPrincipalAssumeRole"
      effect  = "Allow"
      actions = var.trusted_assume_role_actions
      principals = [{
        type        = "AWS"
        identifiers = var.trusted_role_arns
      }]
      conditions = concat(var.assume_role_conditions, local.aws_principal_extra_conditions)
    }] : [],
    length(var.trusted_federated_arns) > 0 ? [{
      sid     = "AllowFederatedAssumeRole"
      effect  = "Allow"
      actions = var.trusted_federated_actions
      principals = [{
        type        = "Federated"
        identifiers = var.trusted_federated_arns
      }]
      conditions = var.assume_role_conditions
    }] : [],
    var.trust_statements
  )
}

# 1. Generate Trust Policy (Assume Role Policy) if raw JSON is not provided
data "aws_iam_policy_document" "assume_role" {
  count = local.use_custom_trust_policy ? 0 : 1

  dynamic "statement" {
    for_each = local.generated_trust_statements
    content {
      sid     = statement.value.sid
      effect  = statement.value.effect
      actions = statement.value.actions

      dynamic "principals" {
        for_each = statement.value.principals
        content {
          type        = principals.value.type
          identifiers = principals.value.identifiers
        }
      }

      dynamic "condition" {
        for_each = statement.value.conditions != null ? statement.value.conditions : []
        content {
          test     = condition.value.test
          variable = condition.value.variable
          values   = condition.value.values
        }
      }
    }
  }
}

# 2. Create the IAM Role
resource "aws_iam_role" "this" {
  name                  = var.role_name
  description           = var.role_description
  path                  = var.path
  max_session_duration  = var.max_session_duration
  permissions_boundary  = var.permissions_boundary
  force_detach_policies = var.force_detach_policies
  assume_role_policy    = local.use_custom_trust_policy ? var.assume_role_policy_json : data.aws_iam_policy_document.assume_role[0].json
  tags                  = var.tags

  lifecycle {
    precondition {
      condition     = local.use_custom_trust_policy || length(local.generated_trust_statements) > 0
      error_message = "Provide assume_role_policy_json or at least one of trusted_role_services, trusted_role_arns, trusted_federated_arns, or trust_statements."
    }
  }
}

# 3. Attach Managed IAM Policies
resource "aws_iam_role_policy_attachment" "managed" {
  count      = length(var.policy_arns)
  role       = aws_iam_role.this.name
  policy_arn = var.policy_arns[count.index]
}

# 4. Attach Named Inline Policies (map of name => json)
resource "aws_iam_role_policy" "inline" {
  for_each = var.inline_policies
  name     = each.key
  role     = aws_iam_role.this.id
  policy   = each.value
}

# 5. Attach Optional Single Custom Inline Policy JSON
resource "aws_iam_role_policy" "custom" {
  count  = var.custom_role_policy_json != null ? 1 : 0
  name   = "${var.role_name}-inline-policy"
  role   = aws_iam_role.this.id
  policy = var.custom_role_policy_json
}

# 6. Build and Attach Declarative Inline Policy Statements
data "aws_iam_policy_document" "inline_statements" {
  count = length(var.inline_policy_statements) > 0 ? 1 : 0

  dynamic "statement" {
    for_each = var.inline_policy_statements
    content {
      sid       = statement.value.sid
      effect    = statement.value.effect
      actions   = statement.value.actions
      resources = statement.value.resources

      dynamic "condition" {
        for_each = statement.value.conditions != null ? statement.value.conditions : []
        content {
          test     = condition.value.test
          variable = condition.value.variable
          values   = condition.value.values
        }
      }
    }
  }
}

resource "aws_iam_role_policy" "inline_statements" {
  count  = length(var.inline_policy_statements) > 0 ? 1 : 0
  name   = "${var.role_name}-declarative-policy"
  role   = aws_iam_role.this.id
  policy = data.aws_iam_policy_document.inline_statements[0].json
}

# 7. Optional EC2 Instance Profile
resource "aws_iam_instance_profile" "this" {
  count = var.create_instance_profile ? 1 : 0
  name  = coalesce(var.instance_profile_name, var.role_name)
  path  = var.path
  role  = aws_iam_role.this.name
  tags  = var.tags
}
