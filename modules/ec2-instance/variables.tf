# Instância EC2 Linux. Padrões seguros: disco raiz criptografado gp3, IMDSv2 obrigatório, sem IP público,
# acesso por AWS Systems Manager (Session Manager) e, opcionalmente, por chave SSH.

###############################################################################
# Instância
###############################################################################
variable "name" {
  description = "Nome da instância (tag Name)."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9._ -]{0,62}$", var.name))
    error_message = "Use de 1 a 63 caracteres: letras, números, espaço, ponto, hífen e underscore."
  }
}

variable "tags" {
  description = "Tags da instância, do volume e dos recursos filhos."
  type        = map(string)
  default     = {}
}

variable "os_image" {
  description = "Sistema operacional (a AMI mais recente é buscada nos parâmetros públicos do SSM): amazon-linux-2023, ubuntu-24.04 ou ubuntu-22.04. Ignorado se ami_id for informado."
  type        = string
  default     = "amazon-linux-2023"

  validation {
    condition     = contains(["amazon-linux-2023", "ubuntu-24.04", "ubuntu-22.04"], var.os_image)
    error_message = "os_image deve ser amazon-linux-2023, ubuntu-24.04 ou ubuntu-22.04."
  }
}

variable "ami_id" {
  description = "ID de uma AMI específica (ami-...). null = usa a mais recente de os_image."
  type        = string
  default     = null
}

variable "instance_type" {
  description = "Tipo da instância (ex.: t3.micro, t3.medium, m6i.large, t4g.small para ARM)."
  type        = string
  default     = "t3.micro"
}

variable "subnet_id" {
  description = "Subnet onde a instância será criada."
  type        = string
}

variable "security_group_ids" {
  description = "Security groups (precisam estar na VPC da subnet). Vazio = security group padrão da VPC."
  type        = list(string)
  default     = []
}

variable "associate_public_ip_address" {
  description = "Atribui IP público. Só funciona em subnet pública; o padrão é não atribuir."
  type        = bool
  default     = false
}

variable "availability_zone" {
  description = "Zona de disponibilidade. null = a da subnet."
  type        = string
  default     = null
}

variable "user_data" {
  description = "Script de inicialização (cloud-init / shell). null = nenhum."
  type        = string
  default     = null
}

variable "monitoring" {
  description = "Monitoramento detalhado no CloudWatch (1 minuto, cobrado à parte)."
  type        = bool
  default     = false
}

variable "ebs_optimized" {
  description = "Otimizada para EBS. null = padrão do tipo da instância."
  type        = bool
  default     = null
}

variable "disable_api_termination" {
  description = "Proteção contra encerramento pela API/console."
  type        = bool
  default     = false
}

variable "iam_instance_profile" {
  description = "Instance profile já existente. Se informado, o módulo não cria role/profile (e ignora enable_ssm)."
  type        = string
  default     = null
}

###############################################################################
# Acesso
###############################################################################
variable "enable_ssm" {
  description = "Cria role + instance profile com AmazonSSMManagedInstanceCore para acesso por Session Manager (sem abrir a porta 22). A instância precisa alcançar os endpoints do SSM (NAT ou VPC endpoints)."
  type        = bool
  default     = true
}

variable "ssh_public_key" {
  description = "Chave PÚBLICA SSH (ssh-ed25519 ... / ssh-rsa ...). Se informada, o módulo cria o key pair. null = sem chave."
  type        = string
  default     = null
}

variable "key_name" {
  description = "Nome de um key pair já existente (ignorado se ssh_public_key for informada)."
  type        = string
  default     = null
}

###############################################################################
# Disco raiz
###############################################################################
variable "root_volume_size" {
  description = "Tamanho do disco raiz (GiB)."
  type        = number
  default     = 20

  validation {
    condition     = var.root_volume_size >= 8 && var.root_volume_size <= 16384
    error_message = "O disco raiz deve ter entre 8 e 16384 GiB."
  }
}

variable "root_volume_type" {
  description = "Tipo do disco raiz: gp3, gp2, io1, io2 ou st1/sc1 não são aceitos como raiz de boot (use gp3 ou gp2 na maioria dos casos)."
  type        = string
  default     = "gp3"

  validation {
    condition     = contains(["gp3", "gp2", "io1", "io2"], var.root_volume_type)
    error_message = "root_volume_type deve ser gp3, gp2, io1 ou io2."
  }
}

variable "root_volume_iops" {
  description = "IOPS do disco raiz (gp3: 3000-16000; io1/io2: obrigatório). null = padrão do tipo."
  type        = number
  default     = null
}

variable "root_volume_throughput" {
  description = "Throughput do disco raiz em MiB/s (só gp3: 125-1000). null = padrão."
  type        = number
  default     = null
}

variable "root_volume_encrypted" {
  description = "Criptografa o disco raiz."
  type        = bool
  default     = true
}

variable "root_volume_kms_key_id" {
  description = "Chave KMS (ARN) do disco raiz. null = chave aws/ebs."
  type        = string
  default     = null
}

variable "root_volume_delete_on_termination" {
  description = "Apaga o disco raiz ao encerrar a instância."
  type        = bool
  default     = true
}

###############################################################################
# Metadados (IMDS)
###############################################################################
variable "imdsv2_required" {
  description = "Exige IMDSv2 (token de sessão). Recomendado."
  type        = bool
  default     = true
}

variable "metadata_hop_limit" {
  description = "Limite de saltos do IMDS (use 2 para contêineres)."
  type        = number
  default     = 1
}
