locals {
  tags = merge(var.tags, { Name = var.name })
}

resource "aws_efs_file_system" "this" {
  creation_token = coalesce(var.creation_token, var.name)

  encrypted  = var.encrypted
  kms_key_id = var.encrypted ? var.kms_key_id : null

  performance_mode                = var.performance_mode
  throughput_mode                 = var.throughput_mode
  provisioned_throughput_in_mibps = var.throughput_mode == "provisioned" ? var.provisioned_throughput_in_mibps : null
  availability_zone_name          = var.availability_zone_name

  dynamic "lifecycle_policy" {
    for_each = var.lifecycle_policy.transition_to_ia != null ? [var.lifecycle_policy.transition_to_ia] : []
    content {
      transition_to_ia = lifecycle_policy.value
    }
  }

  dynamic "lifecycle_policy" {
    for_each = var.lifecycle_policy.transition_to_ia != null && var.lifecycle_policy.transition_to_primary_storage_class != null ? [var.lifecycle_policy.transition_to_primary_storage_class] : []
    content {
      transition_to_primary_storage_class = lifecycle_policy.value
    }
  }

  dynamic "lifecycle_policy" {
    for_each = var.lifecycle_policy.transition_to_archive != null ? [var.lifecycle_policy.transition_to_archive] : []
    content {
      transition_to_archive = lifecycle_policy.value
    }
  }

  protection {
    replication_overwrite_protection = var.replication_overwrite_protection
  }

  tags = local.tags
}

resource "aws_efs_backup_policy" "this" {
  file_system_id = aws_efs_file_system.this.id

  backup_policy {
    status = var.backup_enabled ? "ENABLED" : "DISABLED"
  }
}

resource "aws_efs_file_system_policy" "this" {
  count = var.file_system_policy != null ? 1 : 0

  file_system_id                     = aws_efs_file_system.this.id
  policy                             = var.file_system_policy
  bypass_policy_lockout_safety_check = var.bypass_policy_lockout_safety_check
}

resource "aws_efs_mount_target" "this" {
  for_each = toset(var.subnet_ids)

  file_system_id  = aws_efs_file_system.this.id
  subnet_id       = each.value
  security_groups = length(var.security_group_ids) > 0 ? var.security_group_ids : null
}

resource "aws_efs_access_point" "this" {
  for_each = var.access_points

  file_system_id = aws_efs_file_system.this.id

  dynamic "posix_user" {
    for_each = each.value.posix_user != null ? [each.value.posix_user] : []
    content {
      uid            = posix_user.value.uid
      gid            = posix_user.value.gid
      secondary_gids = posix_user.value.secondary_gids
    }
  }

  dynamic "root_directory" {
    for_each = each.value.root_directory != null ? [each.value.root_directory] : []
    content {
      path = root_directory.value.path

      dynamic "creation_info" {
        for_each = root_directory.value.creation_info != null ? [root_directory.value.creation_info] : []
        content {
          owner_uid   = creation_info.value.owner_uid
          owner_gid   = creation_info.value.owner_gid
          permissions = creation_info.value.permissions
        }
      }
    }
  }

  tags = merge(local.tags, each.value.tags, { Name = each.key })
}

resource "aws_efs_replication_configuration" "this" {
  count = var.replication != null ? 1 : 0

  source_file_system_id = aws_efs_file_system.this.id

  destination {
    region                 = var.replication.region
    availability_zone_name = var.replication.availability_zone_name
    kms_key_id             = var.replication.kms_key_id
    file_system_id         = var.replication.file_system_id
  }
}
