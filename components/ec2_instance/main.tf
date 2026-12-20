terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
    tls = {
      source = "hashicorp/tls"
    }
  }
}

data "aws_region" "current" {}

# 1. Key Pair Configuration
# Automatically generate a 4096-bit RSA private key if create_key_pair = true and no public_key is passed
resource "tls_private_key" "this" {
  count     = var.create_key_pair && var.public_key == null ? 1 : 0
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Register AWS key pair from generated TLS key or user-supplied public_key
resource "aws_key_pair" "this" {
  count      = var.create_key_pair || var.public_key != null ? 1 : 0
  key_name   = coalesce(var.key_name, "${var.name}-key")
  public_key = var.public_key != null ? var.public_key : tls_private_key.this[0].public_key_openssh
  tags       = var.tags
}

locals {
  arch_normalized = lower(var.architecture) == "arm64" ? "arm64" : "x86_64"
}

# Dynamically fetch latest Amazon Linux 2023 AMI if var.ami_id is not provided
data "aws_ami" "amazon_linux_2023" {
  count       = var.ami_id == null ? 1 : 0
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-${local.arch_normalized}"]
  }

  filter {
    name   = "architecture"
    values = [local.arch_normalized]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

locals {
  instance_type       = var.instance_type != null ? var.instance_type : (local.arch_normalized == "arm64" ? "t4g.micro" : "t3.micro")
  ami_id              = var.ami_id != null ? var.ami_id : data.aws_ami.amazon_linux_2023[0].id
  key_name            = var.key_name != null && !var.create_key_pair && var.public_key == null ? var.key_name : try(aws_key_pair.this[0].key_name, null)
  enable_ssh          = var.enable_public_ssh || (var.enable_ssh == true)
  enable_ssm          = var.enable_ssm_public || var.enable_ssm_private
  associate_public_ip = var.associate_public_ip_address != null ? var.associate_public_ip_address : (var.enable_ssm_public ? true : (var.enable_ssm_private ? false : null))

  # Resolve start script / user data from file, inline commands, or both
  selected_user_data_file = var.user_data_file != null ? var.user_data_file : var.start_script_file

  user_data_file_rendered = local.selected_user_data_file != null ? (
    length(var.user_data_vars) > 0 ? templatefile(local.selected_user_data_file, var.user_data_vars) : file(local.selected_user_data_file)
  ) : null

  user_data_raw_rendered = var.user_data != null ? (
    try(fileexists(var.user_data), false) ? (
      length(var.user_data_vars) > 0 ? templatefile(var.user_data, var.user_data_vars) : file(var.user_data)
    ) : var.user_data
  ) : null

  user_data_final = (
    local.user_data_file_rendered != null && local.user_data_raw_rendered != null && local.user_data_file_rendered != local.user_data_raw_rendered ? (
      "${local.user_data_file_rendered}\n${local.user_data_raw_rendered}"
      ) : (
      local.user_data_file_rendered != null ? local.user_data_file_rendered : local.user_data_raw_rendered
    )
  )
}

# 2. IAM Role & Instance Profile (Custom Role, Module-Created Role, and/or SSM)
locals {
  has_custom_role_config  = var.create_iam_role || length(var.iam_role_policy_arns) > 0 || var.iam_role_policy_json != null
  external_role_name      = var.iam_role_name != null ? element(split("/", var.iam_role_name), length(split("/", var.iam_role_name)) - 1) : null
  create_managed_iam_role = var.iam_instance_profile == null && var.iam_role_name == null && (local.has_custom_role_config || local.enable_ssm)
  create_instance_profile = var.iam_instance_profile == null && (var.iam_role_name != null || local.create_managed_iam_role)
  managed_role_name       = coalesce(var.custom_iam_role_name, local.has_custom_role_config ? "${var.name}-role" : "${var.name}-ssm-role")
  managed_profile_name    = local.has_custom_role_config || var.iam_role_name != null ? "${var.name}-profile" : "${var.name}-ssm-profile"
}

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

moved {
  from = aws_iam_role.ssm
  to   = aws_iam_role.this
}

resource "aws_iam_role" "this" {
  count                = local.create_managed_iam_role ? 1 : 0
  name                 = local.managed_role_name
  assume_role_policy   = data.aws_iam_policy_document.ec2_assume_role.json
  permissions_boundary = var.iam_role_permissions_boundary
  tags                 = var.tags
}

resource "aws_iam_role_policy_attachment" "ssm" {
  count      = local.create_managed_iam_role && local.enable_ssm ? 1 : 0
  role       = aws_iam_role.this[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "custom" {
  count      = local.create_managed_iam_role ? length(var.iam_role_policy_arns) : 0
  role       = aws_iam_role.this[0].name
  policy_arn = var.iam_role_policy_arns[count.index]
}

resource "aws_iam_role_policy" "custom" {
  count  = local.create_managed_iam_role && var.iam_role_policy_json != null ? 1 : 0
  name   = "${local.managed_role_name}-inline-policy"
  role   = aws_iam_role.this[0].id
  policy = var.iam_role_policy_json
}

moved {
  from = aws_iam_instance_profile.ssm
  to   = aws_iam_instance_profile.this
}

resource "aws_iam_instance_profile" "this" {
  count = local.create_instance_profile ? 1 : 0
  name  = local.managed_profile_name
  role  = var.iam_role_name != null ? local.external_role_name : aws_iam_role.this[0].name
  tags  = var.tags
}

locals {
  resolved_role_name    = var.iam_role_name != null ? local.external_role_name : try(aws_iam_role.this[0].name, null)
  instance_profile      = var.iam_instance_profile != null ? var.iam_instance_profile : try(aws_iam_instance_profile.this[0].name, null)
  enable_default_egress = var.allow_all_egress != null ? var.allow_all_egress : length(var.egress_rules) == 0
}

# 3. Security Group for Instance
resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "Security group for ${var.name}"
  vpc_id      = var.vpc_id

  dynamic "ingress" {
    for_each = local.enable_ssh ? [1] : []
    content {
      description = "SSH access"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = var.ssh_allowed_cidr_blocks
    }
  }

  dynamic "ingress" {
    for_each = var.ingress_rules
    content {
      description      = ingress.value.description
      from_port        = ingress.value.from_port
      to_port          = ingress.value.to_port
      protocol         = ingress.value.protocol
      cidr_blocks      = length(ingress.value.cidr_blocks) > 0 ? ingress.value.cidr_blocks : null
      ipv6_cidr_blocks = length(ingress.value.ipv6_cidr_blocks) > 0 ? ingress.value.ipv6_cidr_blocks : null
      security_groups  = length(ingress.value.security_groups) > 0 ? ingress.value.security_groups : null
      prefix_list_ids  = length(ingress.value.prefix_list_ids) > 0 ? ingress.value.prefix_list_ids : null
      self             = ingress.value.self
    }
  }

  dynamic "egress" {
    for_each = local.enable_default_egress ? [1] : []
    content {
      description = "Allow all outbound traffic"
      from_port   = 0
      to_port     = 0
      protocol    = "-1"
      cidr_blocks = ["0.0.0.0/0"]
    }
  }

  dynamic "egress" {
    for_each = var.egress_rules
    content {
      description      = egress.value.description
      from_port        = egress.value.from_port
      to_port          = egress.value.to_port
      protocol         = egress.value.protocol
      cidr_blocks      = length(egress.value.cidr_blocks) > 0 ? egress.value.cidr_blocks : null
      ipv6_cidr_blocks = length(egress.value.ipv6_cidr_blocks) > 0 ? egress.value.ipv6_cidr_blocks : null
      security_groups  = length(egress.value.security_groups) > 0 ? egress.value.security_groups : null
      prefix_list_ids  = length(egress.value.prefix_list_ids) > 0 ? egress.value.prefix_list_ids : null
      self             = egress.value.self
    }
  }

  tags = var.tags
}

# 3. Network ACL Rule for SSH (Only created when enable_public_ssh is true)
data "aws_network_acls" "subnet" {
  count  = local.enable_ssh && var.network_acl_id == null ? 1 : 0
  vpc_id = var.vpc_id
  filter {
    name   = "association.subnet-id"
    values = [var.subnet_id]
  }
}

locals {
  target_nacl_id = var.network_acl_id != null ? var.network_acl_id : try(tolist(data.aws_network_acls.subnet[0].ids)[0], null)
}

resource "aws_network_acl_rule" "ssh" {
  count          = local.enable_ssh && local.target_nacl_id != null ? 1 : 0
  network_acl_id = local.target_nacl_id
  rule_number    = var.nacl_ssh_rule_number
  egress         = false
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = var.ssh_allowed_cidr_blocks[0]
  from_port      = 22
  to_port        = 22
}

# 4. VPC Interface Endpoints for SSM Private Subnet Connectivity
resource "aws_security_group" "ssm_endpoints" {
  count       = var.enable_ssm_private && var.create_ssm_endpoints ? 1 : 0
  name        = "${var.name}-ssm-endpoints-sg"
  description = "Security group for SSM VPC Interface Endpoints"
  vpc_id      = var.vpc_id

  ingress {
    description     = "HTTPS from EC2 instance"
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_security_group.this.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "${var.name}-ssm-endpoints-sg" })
}

resource "aws_vpc_endpoint" "ssm" {
  for_each = var.enable_ssm_private && var.create_ssm_endpoints ? toset([
    "ssm",
    "ssmmessages",
    "ec2messages"
  ]) : toset([])

  vpc_id              = var.vpc_id
  service_name        = "com.amazonaws.${data.aws_region.current.name}.${each.key}"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = length(var.private_subnet_ids) > 0 ? var.private_subnet_ids : [var.subnet_id]
  security_group_ids  = [aws_security_group.ssm_endpoints[0].id]

  tags = merge(var.tags, { Name = "${var.name}-vpce-${each.key}" })
}

# 5. EC2 Instance
resource "aws_instance" "this" {
  ami                         = local.ami_id
  instance_type               = local.instance_type
  subnet_id                   = var.subnet_id
  key_name                    = local.key_name
  associate_public_ip_address = local.associate_public_ip
  vpc_security_group_ids      = concat([aws_security_group.this.id], var.additional_security_group_ids)
  iam_instance_profile        = local.instance_profile
  user_data                   = local.user_data_final
  user_data_replace_on_change = var.user_data_replace_on_change

  root_block_device {
    volume_size           = var.volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = merge(var.tags, { Name = var.name })
}
