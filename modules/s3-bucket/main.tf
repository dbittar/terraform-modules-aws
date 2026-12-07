locals {
  is_kms          = startswith(var.sse_algorithm, "aws:kms")
  acls_enabled    = var.object_ownership != "BucketOwnerEnforced"
  notify_any      = var.eventbridge || length(var.lambda_notifications) > 0 || length(var.queue_notifications) > 0 || length(var.topic_notifications) > 0
  versioning_name = var.object_lock_enabled && var.versioning_status == "Disabled" ? "Enabled" : var.versioning_status

  # Como o filtro de cada regra de lifecycle deve ser montado: and (2+ condições), tag (só 1 tag) ou plain.
  lifecycle = {
    for r in var.lifecycle_rules : r.id => merge(r, {
      conditions = (r.prefix != "" ? 1 : 0) + length(r.tags) + (r.object_size_greater_than != null ? 1 : 0) + (r.object_size_less_than != null ? 1 : 0)
      mode = (
        ((r.prefix != "" ? 1 : 0) + length(r.tags) + (r.object_size_greater_than != null ? 1 : 0) + (r.object_size_less_than != null ? 1 : 0)) > 1 ? "and" :
        (length(r.tags) == 1 ? "tag" : "plain")
      )
    })
  }
}

resource "aws_s3_bucket" "this" {
  bucket              = var.bucket
  force_destroy       = var.force_destroy
  object_lock_enabled = var.object_lock_enabled
  tags                = var.tags
}

# Propriedade dos objetos (ACLs). Padrão AWS: BucketOwnerEnforced.
resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    object_ownership = var.object_ownership
  }
}

# Bloqueio de acesso público. Padrão AWS: tudo bloqueado.
resource "aws_s3_bucket_public_access_block" "this" {
  bucket                  = aws_s3_bucket.this.id
  block_public_acls       = var.block_public_acls
  block_public_policy     = var.block_public_policy
  ignore_public_acls      = var.ignore_public_acls
  restrict_public_buckets = var.restrict_public_buckets
}

resource "aws_s3_bucket_acl" "this" {
  count  = var.acl != null && local.acls_enabled ? 1 : 0
  bucket = aws_s3_bucket.this.id
  acl    = var.acl

  depends_on = [aws_s3_bucket_ownership_controls.this, aws_s3_bucket_public_access_block.this]
}

resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id

  versioning_configuration {
    status     = local.versioning_name
    mfa_delete = var.mfa_delete
  }
}

# Criptografia no servidor. Padrão AWS: SSE-S3 (AES256).
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    bucket_key_enabled = var.bucket_key_enabled

    apply_server_side_encryption_by_default {
      sse_algorithm     = var.sse_algorithm
      kms_master_key_id = local.is_kms ? var.kms_master_key_id : null
    }
  }
}

resource "aws_s3_bucket_object_lock_configuration" "this" {
  count  = var.object_lock_enabled && var.object_lock_default_retention != null ? 1 : 0
  bucket = aws_s3_bucket.this.id

  rule {
    default_retention {
      mode  = var.object_lock_default_retention.mode
      days  = var.object_lock_default_retention.days
      years = var.object_lock_default_retention.years
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}

resource "aws_s3_bucket_request_payment_configuration" "this" {
  bucket = aws_s3_bucket.this.id
  payer  = var.request_payer
}

resource "aws_s3_bucket_accelerate_configuration" "this" {
  count  = var.transfer_acceleration != null ? 1 : 0
  bucket = aws_s3_bucket.this.id
  status = var.transfer_acceleration
}

resource "aws_s3_bucket_policy" "this" {
  count  = var.policy != null ? 1 : 0
  bucket = aws_s3_bucket.this.id
  policy = var.policy

  depends_on = [aws_s3_bucket_public_access_block.this]
}

resource "aws_s3_bucket_logging" "this" {
  count         = var.logging != null ? 1 : 0
  bucket        = aws_s3_bucket.this.id
  target_bucket = var.logging.target_bucket
  target_prefix = var.logging.target_prefix
}

resource "aws_s3_bucket_website_configuration" "this" {
  count  = var.website != null ? 1 : 0
  bucket = aws_s3_bucket.this.id

  dynamic "index_document" {
    for_each = var.website.index_document != null ? [var.website.index_document] : []
    content {
      suffix = index_document.value
    }
  }

  dynamic "error_document" {
    for_each = var.website.error_document != null ? [var.website.error_document] : []
    content {
      key = error_document.value
    }
  }

  dynamic "redirect_all_requests_to" {
    for_each = var.website.redirect_all_requests_to != null ? [var.website.redirect_all_requests_to] : []
    content {
      host_name = redirect_all_requests_to.value.host_name
      protocol  = redirect_all_requests_to.value.protocol
    }
  }
}

resource "aws_s3_bucket_cors_configuration" "this" {
  count  = length(var.cors_rules) > 0 ? 1 : 0
  bucket = aws_s3_bucket.this.id

  dynamic "cors_rule" {
    for_each = var.cors_rules
    content {
      id              = cors_rule.value.id
      allowed_methods = cors_rule.value.allowed_methods
      allowed_origins = cors_rule.value.allowed_origins
      allowed_headers = cors_rule.value.allowed_headers
      expose_headers  = cors_rule.value.expose_headers
      max_age_seconds = cors_rule.value.max_age_seconds
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "this" {
  count  = length(var.lifecycle_rules) > 0 ? 1 : 0
  bucket = aws_s3_bucket.this.id

  dynamic "rule" {
    for_each = local.lifecycle
    content {
      id     = rule.value.id
      status = rule.value.enabled ? "Enabled" : "Disabled"

      filter {
        # um único critério de prefixo/tamanho
        prefix                   = rule.value.mode == "plain" ? rule.value.prefix : null
        object_size_greater_than = rule.value.mode == "plain" ? rule.value.object_size_greater_than : null
        object_size_less_than    = rule.value.mode == "plain" ? rule.value.object_size_less_than : null

        # uma única tag
        dynamic "tag" {
          for_each = rule.value.mode == "tag" ? rule.value.tags : {}
          content {
            key   = tag.key
            value = tag.value
          }
        }

        # duas ou mais condições combinadas
        dynamic "and" {
          for_each = rule.value.mode == "and" ? [1] : []
          content {
            prefix                   = rule.value.prefix != "" ? rule.value.prefix : null
            tags                     = length(rule.value.tags) > 0 ? rule.value.tags : null
            object_size_greater_than = rule.value.object_size_greater_than
            object_size_less_than    = rule.value.object_size_less_than
          }
        }
      }

      dynamic "abort_incomplete_multipart_upload" {
        for_each = rule.value.abort_incomplete_multipart_upload_days != null ? [rule.value.abort_incomplete_multipart_upload_days] : []
        content {
          days_after_initiation = abort_incomplete_multipart_upload.value
        }
      }

      dynamic "expiration" {
        for_each = rule.value.expiration != null ? [rule.value.expiration] : []
        content {
          days                         = expiration.value.days
          date                         = expiration.value.date
          expired_object_delete_marker = expiration.value.expired_object_delete_marker
        }
      }

      dynamic "noncurrent_version_expiration" {
        for_each = rule.value.noncurrent_version_expiration != null ? [rule.value.noncurrent_version_expiration] : []
        content {
          noncurrent_days           = noncurrent_version_expiration.value.noncurrent_days
          newer_noncurrent_versions = noncurrent_version_expiration.value.newer_noncurrent_versions
        }
      }

      dynamic "transition" {
        for_each = rule.value.transitions
        content {
          days          = transition.value.days
          date          = transition.value.date
          storage_class = transition.value.storage_class
        }
      }

      dynamic "noncurrent_version_transition" {
        for_each = rule.value.noncurrent_version_transitions
        content {
          noncurrent_days           = noncurrent_version_transition.value.noncurrent_days
          storage_class             = noncurrent_version_transition.value.storage_class
          newer_noncurrent_versions = noncurrent_version_transition.value.newer_noncurrent_versions
        }
      }
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}

resource "aws_s3_bucket_replication_configuration" "this" {
  count  = var.replication != null ? 1 : 0
  bucket = aws_s3_bucket.this.id
  role   = var.replication.role_arn

  dynamic "rule" {
    for_each = var.replication.rules
    content {
      id       = rule.value.id
      status   = rule.value.status
      priority = rule.value.priority

      filter {
        prefix = rule.value.prefix
      }

      delete_marker_replication {
        status = rule.value.delete_marker_replication ? "Enabled" : "Disabled"
      }

      destination {
        bucket        = rule.value.destination.bucket
        storage_class = rule.value.destination.storage_class
        account       = rule.value.destination.account

        dynamic "encryption_configuration" {
          for_each = rule.value.destination.kms_key_id != null ? [rule.value.destination.kms_key_id] : []
          content {
            replica_kms_key_id = encryption_configuration.value
          }
        }
      }
    }
  }

  depends_on = [aws_s3_bucket_versioning.this]
}

resource "aws_s3_bucket_intelligent_tiering_configuration" "this" {
  for_each = { for c in var.intelligent_tiering : c.name => c }
  bucket   = aws_s3_bucket.this.id
  name     = each.value.name
  status   = each.value.status

  dynamic "filter" {
    for_each = each.value.prefix != null ? [each.value.prefix] : []
    content {
      prefix = filter.value
    }
  }

  dynamic "tiering" {
    for_each = each.value.tiering
    content {
      access_tier = tiering.value.access_tier
      days        = tiering.value.days
    }
  }
}

resource "aws_s3_bucket_metric" "this" {
  for_each = { for m in var.metrics : m.name => m }
  bucket   = aws_s3_bucket.this.id
  name     = each.value.name

  dynamic "filter" {
    for_each = each.value.prefix != null ? [each.value.prefix] : []
    content {
      prefix = filter.value
    }
  }
}

resource "aws_s3_bucket_inventory" "this" {
  for_each                 = { for i in var.inventory : i.name => i }
  bucket                   = aws_s3_bucket.this.id
  name                     = each.value.name
  enabled                  = each.value.enabled
  included_object_versions = each.value.included_object_versions
  optional_fields          = each.value.optional_fields

  schedule {
    frequency = each.value.frequency
  }

  dynamic "filter" {
    for_each = each.value.prefix != null ? [each.value.prefix] : []
    content {
      prefix = filter.value
    }
  }

  destination {
    bucket {
      format     = each.value.format
      bucket_arn = each.value.destination_bucket_arn
      prefix     = each.value.destination_prefix
      account_id = each.value.destination_account_id
    }
  }
}

resource "aws_s3_bucket_notification" "this" {
  count       = local.notify_any ? 1 : 0
  bucket      = aws_s3_bucket.this.id
  eventbridge = var.eventbridge

  dynamic "lambda_function" {
    for_each = var.lambda_notifications
    content {
      id                  = lambda_function.value.id
      lambda_function_arn = lambda_function.value.lambda_function_arn
      events              = lambda_function.value.events
      filter_prefix       = lambda_function.value.filter_prefix
      filter_suffix       = lambda_function.value.filter_suffix
    }
  }

  dynamic "queue" {
    for_each = var.queue_notifications
    content {
      id            = queue.value.id
      queue_arn     = queue.value.queue_arn
      events        = queue.value.events
      filter_prefix = queue.value.filter_prefix
      filter_suffix = queue.value.filter_suffix
    }
  }

  dynamic "topic" {
    for_each = var.topic_notifications
    content {
      id            = topic.value.id
      topic_arn     = topic.value.topic_arn
      events        = topic.value.events
      filter_prefix = topic.value.filter_prefix
      filter_suffix = topic.value.filter_suffix
    }
  }
}
