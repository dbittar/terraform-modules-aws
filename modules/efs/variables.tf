# Padrões: os mesmos que o console da AWS propõe ao criar um sistema de arquivos EFS (criptografado, uso geral,
# throughput Elastic, ciclo de vida para IA após 30 dias e retorno após 1 acesso, backup automático ligado).
# O que a AWS não configura por padrão (política, access points, replicação, KMS próprio...) fica desligado.

###############################################################################
# Sistema de arquivos
###############################################################################
variable "name" {
  description = "Nome do sistema de arquivos (tag Name). Também é o creation_token, se este não for informado."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9._-]{1,64}$", var.name))
    error_message = "Use de 1 a 64 caracteres: letras, números, ponto, hífen e underscore."
  }
}

variable "creation_token" {
  description = "Token único de criação (idempotência). null = usa o nome."
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags do sistema de arquivos e dos recursos filhos."
  type        = map(string)
  default     = {}
}

variable "encrypted" {
  description = "Criptografia em repouso. Padrão do console AWS: ligada."
  type        = bool
  default     = true
}

variable "kms_key_id" {
  description = "ARN ou ID da chave KMS (exige encrypted = true). null = chave gerenciada aws/elasticfilesystem."
  type        = string
  default     = null
}

variable "performance_mode" {
  description = "generalPurpose (padrão) ou maxIO. Não pode ser alterado depois e maxIO não vale com Elastic nem One Zone."
  type        = string
  default     = "generalPurpose"

  validation {
    condition     = contains(["generalPurpose", "maxIO"], var.performance_mode)
    error_message = "performance_mode deve ser generalPurpose ou maxIO."
  }
}

variable "throughput_mode" {
  description = "elastic (padrão do console), bursting ou provisioned."
  type        = string
  default     = "elastic"

  validation {
    condition     = contains(["elastic", "bursting", "provisioned"], var.throughput_mode)
    error_message = "throughput_mode deve ser elastic, bursting ou provisioned."
  }
}

variable "provisioned_throughput_in_mibps" {
  description = "MiB/s provisionados (só com throughput_mode = provisioned)."
  type        = number
  default     = null
}

variable "availability_zone_name" {
  description = "Zona de disponibilidade para EFS One Zone (ex.: sa-east-1a). null = Regional (padrão)."
  type        = string
  default     = null
}

variable "replication_overwrite_protection" {
  description = "Proteção contra sobrescrita por replicação: ENABLED (padrão AWS) ou DISABLED (necessário para ser destino de uma replicação)."
  type        = string
  default     = "ENABLED"

  validation {
    condition     = contains(["ENABLED", "DISABLED"], var.replication_overwrite_protection)
    error_message = "replication_overwrite_protection deve ser ENABLED ou DISABLED."
  }
}

###############################################################################
# Ciclo de vida (armazenamento infrequente e arquivo)
###############################################################################
variable "lifecycle_policy" {
  description = <<-EOT
    Gerenciamento do ciclo de vida. Valores aceitos:
    transition_to_ia: AFTER_1_DAY, AFTER_7_DAYS, AFTER_14_DAYS, AFTER_30_DAYS (padrão console), AFTER_60_DAYS, AFTER_90_DAYS, AFTER_180_DAYS, AFTER_270_DAYS, AFTER_365_DAYS (null = não usar IA);
    transition_to_primary_storage_class: AFTER_1_ACCESS (padrão console) ou null (só vale com transition_to_ia);
    transition_to_archive: AFTER_1_DAY ... AFTER_365_DAYS (exige throughput elastic ou provisioned).
  EOT
  type = object({
    transition_to_ia                    = optional(string, "AFTER_30_DAYS")
    transition_to_primary_storage_class = optional(string, "AFTER_1_ACCESS")
    transition_to_archive               = optional(string)
  })
  default = {}
}

###############################################################################
# Backup, política e replicação
###############################################################################
variable "backup_enabled" {
  description = "Backup automático (AWS Backup). Padrão do console: ligado."
  type        = bool
  default     = true
}

variable "file_system_policy" {
  description = "Política de recursos do sistema de arquivos em JSON. null = sem política (acesso por IAM + security group)."
  type        = string
  default     = null
}

variable "bypass_policy_lockout_safety_check" {
  description = "Ignora a verificação de segurança que evita travar o acesso ao aplicar a política."
  type        = bool
  default     = false
}

variable "replication" {
  description = "Replicação para outra região/zona: { region, availability_zone_name, kms_key_id, file_system_id }. Informe region ou availability_zone_name. null = sem replicação."
  type = object({
    region                 = optional(string)
    availability_zone_name = optional(string)
    kms_key_id             = optional(string)
    file_system_id         = optional(string)
  })
  default = null
}

###############################################################################
# Rede (mount targets)
###############################################################################
variable "subnet_ids" {
  description = "Subnets onde criar mount targets (uma por zona de disponibilidade). Vazio = nenhum mount target."
  type        = list(string)
  default     = []
}

variable "security_group_ids" {
  description = "Security groups dos mount targets (porta NFS 2049). Vazio = security group padrão da VPC."
  type        = list(string)
  default     = []
}

###############################################################################
# Access points
###############################################################################
variable "access_points" {
  description = "Access points por nome: posix_user { uid, gid, secondary_gids }, root_directory { path, creation_info { owner_uid, owner_gid, permissions } }."
  type = map(object({
    posix_user = optional(object({
      uid            = number
      gid            = number
      secondary_gids = optional(list(number))
    }))
    root_directory = optional(object({
      path = optional(string, "/")
      creation_info = optional(object({
        owner_uid   = number
        owner_gid   = number
        permissions = string
      }))
    }))
    tags = optional(map(string), {})
  }))
  default = {}
}
