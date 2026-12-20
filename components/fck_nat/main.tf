terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

locals {
  arch_normalized         = lower(var.architecture) == "arm64" ? "arm64" : "x86_64"
  instance_type           = var.instance_type != null ? var.instance_type : (local.arch_normalized == "arm64" ? "t4g.nano" : "t3.nano")
  all_private_subnet_ids  = distinct(compact(concat(var.private_subnet_id != null ? [var.private_subnet_id] : [], var.private_subnet_ids)))
  explicit_rt_ids         = distinct(compact(concat(var.private_route_table_id != null ? [var.private_route_table_id] : [], var.private_route_table_ids)))
  discover_route_tables   = var.create_private_route && length(local.explicit_rt_ids) == 0 && length(local.all_private_subnet_ids) > 0
  create_ssm_role         = var.enable_ssm && var.iam_instance_profile == null
  resolved_eip_alloc_id   = var.eip_allocation_id != null ? var.eip_allocation_id : try(aws_eip.this[0].id, null)
  resolved_ami_id         = var.ami_id != null ? var.ami_id : data.aws_ami.fck_nat[0].id
  resolved_instance_prof  = var.iam_instance_profile != null ? var.iam_instance_profile : try(aws_iam_instance_profile.ssm[0].name, null)
  ssh_ingress_cidr_blocks = var.enable_ssh && length(var.ssh_allowed_cidr_blocks) > 0 ? var.ssh_allowed_cidr_blocks : []
}

# 1. VPC & Private Subnet Lookups
data "aws_vpc" "selected" {
  id = var.vpc_id
}

data "aws_subnet" "private" {
  count = length(var.allowed_cidr_blocks) == 0 ? length(local.all_private_subnet_ids) : 0
  id    = local.all_private_subnet_ids[count.index]
}

data "aws_route_tables" "private_by_subnet" {
  count  = local.discover_route_tables ? length(local.all_private_subnet_ids) : 0
  vpc_id = var.vpc_id

  filter {
    name   = "association.subnet-id"
    values = [local.all_private_subnet_ids[count.index]]
  }
}

locals {
  ingress_cidr_blocks = (
    length(var.allowed_cidr_blocks) > 0
    ? var.allowed_cidr_blocks
    : (
      length(data.aws_subnet.private) > 0
      ? [for s in data.aws_subnet.private : s.cidr_block]
      : [data.aws_vpc.selected.cidr_block]
    )
  )
}

# 2. Fetch Latest Official fck-nat AMI (Amazon Linux 2023)
data "aws_ami" "fck_nat" {
  count       = var.ami_id == null ? 1 : 0
  most_recent = true
  owners      = ["568608671756"]

  filter {
    name   = "name"
    values = ["fck-nat-al2023-*"]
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

# 3. Optional SSM IAM Role & Instance Profile
data "aws_iam_policy_document" "ec2_assume_role" {
  count = local.create_ssm_role ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "ssm" {
  count              = local.create_ssm_role ? 1 : 0
  name               = "${var.name}-ssm-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role[0].json
  tags               = merge(var.tags, { Name = "${var.name}-ssm-role" })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  count      = local.create_ssm_role ? 1 : 0
  role       = aws_iam_role.ssm[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "ssm" {
  count = local.create_ssm_role ? 1 : 0
  name  = "${var.name}-ssm-profile"
  role  = aws_iam_role.ssm[0].name
  tags  = merge(var.tags, { Name = "${var.name}-ssm-profile" })
}

# 4. Security Group & ENI (with Source/Destination Check Disabled)
resource "aws_security_group" "this" {
  name        = "${var.name}-sg"
  description = "Security group for ${var.name} NAT instance"
  vpc_id      = var.vpc_id

  ingress {
    description = "Allow traffic from private subnets / VPC to route through fck-nat"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = local.ingress_cidr_blocks
  }

  dynamic "ingress" {
    for_each = length(local.ssh_ingress_cidr_blocks) > 0 ? [1] : []
    content {
      description = "Optional SSH access"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = local.ssh_ingress_cidr_blocks
    }
  }

  egress {
    description = "Allow all outbound internet traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "${var.name}-sg" })
}

resource "aws_network_interface" "this" {
  subnet_id         = var.public_subnet_id
  security_groups   = [aws_security_group.this.id]
  source_dest_check = false
  tags              = merge(var.tags, { Name = "${var.name}-eni" })
}

# 5. Elastic IP & Association
resource "aws_eip" "this" {
  count  = var.eip_allocation_id == null && var.allocate_eip ? 1 : 0
  domain = "vpc"
  tags   = merge(var.tags, { Name = "${var.name}-eip" })
}

resource "aws_eip_association" "this" {
  count                = local.resolved_eip_alloc_id != null ? 1 : 0
  network_interface_id = aws_network_interface.this.id
  allocation_id        = local.resolved_eip_alloc_id
}

# 6. fck-nat EC2 Instance
resource "aws_instance" "this" {
  ami                  = local.resolved_ami_id
  instance_type        = local.instance_type
  key_name             = var.key_name
  iam_instance_profile = local.resolved_instance_prof

  network_interface {
    network_interface_id = aws_network_interface.this.id
    device_index         = 0
  }

  tags = merge(var.tags, { Name = var.name })
}

# 7. Private Route Table Routing (0.0.0.0/0 -> fck-nat ENI)
resource "aws_route" "private_explicit" {
  count                  = var.create_private_route ? length(local.explicit_rt_ids) : 0
  route_table_id         = local.explicit_rt_ids[count.index]
  destination_cidr_block = "0.0.0.0/0"
  network_interface_id   = aws_network_interface.this.id
}

resource "aws_route" "private_discovered" {
  for_each               = local.discover_route_tables ? toset(distinct(flatten(data.aws_route_tables.private_by_subnet[*].ids))) : toset([])
  route_table_id         = each.value
  destination_cidr_block = "0.0.0.0/0"
  network_interface_id   = aws_network_interface.this.id
}
