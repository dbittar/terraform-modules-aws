locals {
  tags = merge(var.tags, { Name = var.name })

  # Tipos Graviton (ARM): t4g, m6g, c7g, r6gd, x2gd, im4gn, is4gen, a1...
  arm = can(regex("^(a1|[a-z]+[0-9]+g[a-z0-9]*)\\.", var.instance_type))
  arch = local.arm ? "arm64" : "x86_64"

  ssm_parameters = {
    "amazon-linux-2023" = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-${local.arch}"
    "ubuntu-24.04"      = "/aws/service/canonical/ubuntu/server/24.04/stable/current/${local.arm ? "arm64" : "amd64"}/hvm/ebs-gp3/ami-id"
    "ubuntu-22.04"      = "/aws/service/canonical/ubuntu/server/22.04/stable/current/${local.arm ? "arm64" : "amd64"}/hvm/ebs-gp3/ami-id"
  }

  create_profile = var.enable_ssm && var.iam_instance_profile == null
  profile_name   = var.iam_instance_profile != null ? var.iam_instance_profile : (local.create_profile ? aws_iam_instance_profile.this[0].name : null)
  key_name       = var.ssh_public_key != null ? aws_key_pair.this[0].key_name : var.key_name
}

data "aws_ssm_parameter" "ami" {
  count = var.ami_id == null ? 1 : 0
  name  = local.ssm_parameters[var.os_image]
}

resource "aws_key_pair" "this" {
  count = var.ssh_public_key != null ? 1 : 0

  key_name_prefix = "${substr(replace(var.name, " ", "-"), 0, 40)}-"
  public_key      = var.ssh_public_key
  tags            = local.tags
}

data "aws_iam_policy_document" "assume" {
  count = local.create_profile ? 1 : 0

  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "this" {
  count = local.create_profile ? 1 : 0

  name_prefix        = "${substr(replace(var.name, " ", "-"), 0, 30)}-ec2-"
  assume_role_policy = data.aws_iam_policy_document.assume[0].json
  tags               = local.tags
}

resource "aws_iam_role_policy_attachment" "ssm" {
  count = local.create_profile ? 1 : 0

  role       = aws_iam_role.this[0].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "this" {
  count = local.create_profile ? 1 : 0

  name_prefix = "${substr(replace(var.name, " ", "-"), 0, 30)}-ec2-"
  role        = aws_iam_role.this[0].name
  tags        = local.tags
}

resource "aws_instance" "this" {
  ami                         = var.ami_id != null ? var.ami_id : nonsensitive(data.aws_ssm_parameter.ami[0].value)
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  availability_zone           = var.availability_zone
  vpc_security_group_ids      = length(var.security_group_ids) > 0 ? var.security_group_ids : null
  associate_public_ip_address = var.associate_public_ip_address
  key_name                    = local.key_name
  iam_instance_profile        = local.profile_name
  user_data                   = var.user_data
  user_data_replace_on_change = false
  monitoring                  = var.monitoring
  ebs_optimized               = var.ebs_optimized
  disable_api_termination     = var.disable_api_termination

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = var.imdsv2_required ? "required" : "optional"
    http_put_response_hop_limit = var.metadata_hop_limit
  }

  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = var.root_volume_type
    iops                  = var.root_volume_iops
    throughput            = var.root_volume_type == "gp3" ? var.root_volume_throughput : null
    encrypted             = var.root_volume_encrypted
    kms_key_id            = var.root_volume_encrypted ? var.root_volume_kms_key_id : null
    delete_on_termination = var.root_volume_delete_on_termination
    tags                  = local.tags
  }

  tags        = local.tags
  volume_tags = local.tags

  lifecycle {
    # A AMI "mais recente" muda com o tempo; sem isto, qualquer alteração futura recriaria a instância.
    ignore_changes = [ami, user_data]
  }
}
