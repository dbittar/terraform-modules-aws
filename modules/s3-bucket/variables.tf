# Todas as variáveis opcionais têm como padrão o comportamento atual da AWS para um bucket novo
# (ou "desligado", quando a AWS não configura o recurso por padrão). Assim o módulo cria um bucket
# idêntico ao do console e qualquer ajuste futuro é só passar a variável.

###############################################################################
# Bucket
###############################################################################
variable "bucket" {
  description = "Nome do bucket (3-63 caracteres, minúsculas, números, ponto e hífen; único em toda a AWS)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.bucket)) && !can(regex("\\.\\.|\\.-|-\\.", var.bucket))
    error_message = "O nome do bucket deve ter de 3 a 63 caracteres (minúsculas, números, ponto e hífen), começar e terminar com letra ou número."
  }
}

variable "force_destroy" {
  description = "Permite destruir o bucket mesmo com objetos (e versões). Padrão AWS: não."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags do bucket."
  type        = map(string)
  default     = {}
}

variable "request_payer" {
  description = "Quem paga pelas requisições e transferências: BucketOwner ou Requester."
  type        = string
  default     = "BucketOwner"

  validation {
    condition     = contains(["BucketOwner", "Requester"], var.request_payer)
    error_message = "request_payer deve ser BucketOwner ou Requester."
  }
}

variable "transfer_acceleration" {
  description = "Transfer Acceleration: null (não configurar, padrão AWS), Enabled ou Suspended."
  type        = string
  default     = null

  validation {
    condition     = var.transfer_acceleration == null || contains(["Enabled", "Suspended"], coalesce(var.transfer_acceleration, "Enabled"))
    error_message = "transfer_acceleration deve ser null, Enabled ou Suspended."
  }
}

###############################################################################
# Propriedade dos objetos e ACL
###############################################################################
variable "object_ownership" {
  description = "Propriedade dos objetos: BucketOwnerEnforced (padrão AWS, ACLs desativadas), BucketOwnerPreferred ou ObjectWriter."
  type        = string
  default     = "BucketOwnerEnforced"

  validation {
    condition     = contains(["BucketOwnerEnforced", "BucketOwnerPreferred", "ObjectWriter"], var.object_ownership)
    error_message = "object_ownership inválido."
  }
}

variable "acl" {
  description = "ACL pronta (private, public-read, ...). Só vale quando object_ownership != BucketOwnerEnforced. null = não configurar."
  type        = string
  default     = null
}

###############################################################################
# Acesso público (padrão AWS para buckets novos: tudo bloqueado)
###############################################################################
variable "block_public_acls" {
  description = "Bloqueia novas ACLs públicas."
  type        = bool
  default     = true
}

variable "block_public_policy" {
  description = "Bloqueia políticas de bucket públicas."
  type        = bool
  default     = true
}

variable "ignore_public_acls" {
  description = "Ignora ACLs públicas existentes."
  type        = bool
  default     = true
}

variable "restrict_public_buckets" {
  description = "Restringe acesso a buckets com políticas públicas."
  type        = bool
  default     = true
}

###############################################################################
# Versionamento
###############################################################################
variable "versioning_status" {
  description = "Versionamento: Disabled (padrão AWS), Enabled ou Suspended."
  type        = string
  default     = "Disabled"

  validation {
    condition     = contains(["Disabled", "Enabled", "Suspended"], var.versioning_status)
    error_message = "versioning_status deve ser Disabled, Enabled ou Suspended."
  }
}

variable "mfa_delete" {
  description = "MFA Delete: Disabled (padrão AWS) ou Enabled (exige credenciais root com MFA)."
  type        = string
  default     = "Disabled"

  validation {
    condition     = contains(["Disabled", "Enabled"], var.mfa_delete)
    error_message = "mfa_delete deve ser Disabled ou Enabled."
  }
}

###############################################################################
# Criptografia (padrão AWS: SSE-S3 / AES256)
###############################################################################
variable "sse_algorithm" {
  description = "Algoritmo de criptografia no servidor: AES256 (SSE-S3, padrão AWS), aws:kms ou aws:kms:dsse."
  type        = string
  default     = "AES256"

  validation {
    condition     = contains(["AES256", "aws:kms", "aws:kms:dsse"], var.sse_algorithm)
    error_message = "sse_algorithm deve ser AES256, aws:kms ou aws:kms:dsse."
  }
}

variable "kms_master_key_id" {
  description = "ARN ou ID da chave KMS (usado com sse_algorithm aws:kms). null = chave gerenciada aws/s3."
  type        = string
  default     = null
}

variable "bucket_key_enabled" {
  description = "Usa S3 Bucket Key para reduzir custo de chamadas ao KMS."
  type        = bool
  default     = false
}

###############################################################################
# Object Lock
###############################################################################
variable "object_lock_enabled" {
  description = "Habilita Object Lock (só na criação; exige e liga o versionamento)."
  type        = bool
  default     = false
}

variable "object_lock_default_retention" {
  description = "Retenção padrão do Object Lock: { mode = GOVERNANCE|COMPLIANCE, days = n } ou { mode, years = n }. null = sem retenção padrão."
  type = object({
    mode  = string
    days  = optional(number)
    years = optional(number)
  })
  default = null
}

###############################################################################
# Política do bucket
###############################################################################
variable "policy" {
  description = "Política do bucket em JSON. null = sem política."
  type        = string
  default     = null
}

###############################################################################
# Logs de acesso ao servidor
###############################################################################
variable "logging" {
  description = "Logs de acesso: { target_bucket, target_prefix }. null = desligado (padrão AWS)."
  type = object({
    target_bucket = string
    target_prefix = optional(string, "")
  })
  default = null
}

###############################################################################
# Site estático
###############################################################################
variable "website" {
  description = "Hospedagem de site estático. Informe index_document (e opcionalmente error_document) ou redirect_all_requests_to. null = desligado."
  type = object({
    index_document           = optional(string)
    error_document           = optional(string)
    redirect_all_requests_to = optional(object({ host_name = string, protocol = optional(string) }))
  })
  default = null
}

###############################################################################
# CORS
###############################################################################
variable "cors_rules" {
  description = "Regras de CORS."
  type = list(object({
    id              = optional(string)
    allowed_methods = list(string)
    allowed_origins = list(string)
    allowed_headers = optional(list(string), [])
    expose_headers  = optional(list(string), [])
    max_age_seconds = optional(number)
  }))
  default = []
}

###############################################################################
# Lifecycle
###############################################################################
variable "lifecycle_rules" {
  description = "Regras de ciclo de vida (transições e expiração)."
  type = list(object({
    id                                     = string
    enabled                                = optional(bool, true)
    prefix                                 = optional(string, "")
    tags                                   = optional(map(string), {})
    object_size_greater_than               = optional(number)
    object_size_less_than                  = optional(number)
    abort_incomplete_multipart_upload_days = optional(number)
    expiration = optional(object({
      days                         = optional(number)
      date                         = optional(string)
      expired_object_delete_marker = optional(bool)
    }))
    noncurrent_version_expiration = optional(object({
      noncurrent_days           = number
      newer_noncurrent_versions = optional(number)
    }))
    transitions = optional(list(object({
      days          = optional(number)
      date          = optional(string)
      storage_class = string
    })), [])
    noncurrent_version_transitions = optional(list(object({
      noncurrent_days           = number
      storage_class             = string
      newer_noncurrent_versions = optional(number)
    })), [])
  }))
  default = []
}

###############################################################################
# Replicação
###############################################################################
variable "replication" {
  description = "Replicação entre buckets (o versionamento precisa estar Enabled nos dois lados)."
  type = object({
    role_arn = string
    rules = list(object({
      id                        = string
      status                    = optional(string, "Enabled")
      priority                  = optional(number)
      prefix                    = optional(string, "")
      delete_marker_replication = optional(bool, false)
      destination = object({
        bucket        = string
        storage_class = optional(string)
        account       = optional(string)
        kms_key_id    = optional(string)
      })
    }))
  })
  default = null
}

###############################################################################
# Camadas e métricas
###############################################################################
variable "intelligent_tiering" {
  description = "Configurações de Intelligent-Tiering de arquivamento."
  type = list(object({
    name   = string
    status = optional(string, "Enabled")
    prefix = optional(string)
    tiering = list(object({
      access_tier = string # ARCHIVE_ACCESS ou DEEP_ARCHIVE_ACCESS
      days        = number
    }))
  }))
  default = []
}

variable "metrics" {
  description = "Métricas de requisição do CloudWatch (name = EntireBucket para o bucket todo)."
  type = list(object({
    name   = string
    prefix = optional(string)
  }))
  default = []
}

variable "inventory" {
  description = "Relatórios de inventário do S3."
  type = list(object({
    name                     = string
    enabled                  = optional(bool, true)
    included_object_versions = optional(string, "All")
    frequency                = optional(string, "Weekly")
    format                   = optional(string, "CSV")
    optional_fields          = optional(list(string), [])
    prefix                   = optional(string)
    destination_bucket_arn   = string
    destination_prefix       = optional(string)
    destination_account_id   = optional(string)
  }))
  default = []
}

###############################################################################
# Notificações de eventos
###############################################################################
variable "eventbridge" {
  description = "Envia os eventos do bucket para o Amazon EventBridge."
  type        = bool
  default     = false
}

variable "lambda_notifications" {
  description = "Notificações para funções Lambda (a permissão de invocação é responsabilidade de quem chama)."
  type = list(object({
    id                  = optional(string)
    lambda_function_arn = string
    events              = list(string)
    filter_prefix       = optional(string)
    filter_suffix       = optional(string)
  }))
  default = []
}

variable "queue_notifications" {
  description = "Notificações para filas SQS."
  type = list(object({
    id            = optional(string)
    queue_arn     = string
    events        = list(string)
    filter_prefix = optional(string)
    filter_suffix = optional(string)
  }))
  default = []
}

variable "topic_notifications" {
  description = "Notificações para tópicos SNS."
  type = list(object({
    id            = optional(string)
    topic_arn     = string
    events        = list(string)
    filter_prefix = optional(string)
    filter_suffix = optional(string)
  }))
  default = []
}
