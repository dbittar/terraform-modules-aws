# efs

Amazon EFS (Elastic File System) com **todas as configurações** expostas como variáveis. Os padrões são os que o console da AWS propõe: criptografado, uso geral, throughput Elastic, ciclo de vida para IA após 30 dias (volta ao primário no 1º acesso) e backup automático ligado. O que a AWS não configura por padrão (política, access points, replicação, chave KMS própria, mount targets) fica desligado.

## Uso mínimo

```hcl
module "efs" {
  source = "git::https://github.com/dbittar/terraform-modules-aws.git//modules/efs?ref=v1.1.0"

  name               = "meuprojeto-dev-arquivos"
  subnet_ids         = ["subnet-0aaa1111bbb22222c", "subnet-0ddd3333eee44444f"]
  security_group_ids = ["sg-0123456789abcdef0"]
  tags               = { environment = "dev" }
}
```

## Exemplo com mais opções

```hcl
module "efs" {
  source = "git::https://github.com/dbittar/terraform-modules-aws.git//modules/efs?ref=v1.1.0"

  name       = "meuprojeto-prd-arquivos"
  kms_key_id = "arn:aws:kms:sa-east-1:111122223333:key/..."
  subnet_ids = ["subnet-..."]

  lifecycle_policy = { transition_to_ia = "AFTER_60_DAYS", transition_to_archive = "AFTER_180_DAYS" }

  access_points = {
    app = {
      posix_user     = { uid = 1000, gid = 1000 }
      root_directory = { path = "/app", creation_info = { owner_uid = 1000, owner_gid = 1000, permissions = "0755" } }
    }
  }
}
```

## Variáveis

`name`, `creation_token`, `tags`, `encrypted`, `kms_key_id`, `performance_mode`, `throughput_mode`, `provisioned_throughput_in_mibps`, `availability_zone_name`, `replication_overwrite_protection`, `lifecycle_policy`, `backup_enabled`, `file_system_policy`, `bypass_policy_lockout_safety_check`, `replication`, `subnet_ids`, `security_group_ids`, `access_points`. A descrição de cada uma está em `variables.tf`.

## Saídas

`id`, `arn`, `dns_name`, `mount_target_ids`, `mount_target_dns_names`, `access_point_ids`, `access_point_arns`.

## Observações

- `performance_mode`, `encrypted`, `kms_key_id`, `creation_token` e `availability_zone_name` não podem ser alterados depois (a AWS recria o sistema de arquivos).
- Throughput `elastic` e `transition_to_archive` não valem com `maxIO`; `transition_to_archive` exige throughput elastic ou provisioned.
- Cada subnet deve estar em uma zona de disponibilidade diferente (um mount target por zona).
- Requer provider `hashicorp/aws` >= 5.30 e Terraform >= 1.5.
