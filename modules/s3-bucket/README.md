# s3-bucket

Bucket Amazon S3 com **todas as configurações** do recurso expostas como variáveis. Todo valor opcional tem como padrão o comportamento da AWS para um bucket novo (ou "desligado" quando a AWS não configura o recurso), então `bucket = "meu-bucket"` já cria um bucket igual ao do console.

## Padrões (iguais aos da AWS)

| Configuração | Padrão |
|---|---|
| Propriedade dos objetos | `BucketOwnerEnforced` (ACLs desativadas) |
| Bloqueio de acesso público | os 4 bloqueios ligados |
| Versionamento | `Disabled` |
| Criptografia | SSE-S3 (`AES256`) |
| Request payer | `BucketOwner` |
| `force_destroy` | `false` |
| Object Lock, logging, website, CORS, lifecycle, replicação, tiering, métricas, inventário, notificações, policy, transfer acceleration | desligados |

## Uso mínimo

```hcl
module "bucket" {
  source = "git::https://github.com/dbittar/terraform-modules-aws.git//modules/s3-bucket?ref=v1.0.0"

  bucket = "meu-projeto-dev-dados"
  tags   = { environment = "dev" }
}
```

## Exemplo com mais opções

```hcl
module "bucket" {
  source = "git::https://github.com/dbittar/terraform-modules-aws.git//modules/s3-bucket?ref=v1.0.0"

  bucket            = "meu-projeto-prd-dados"
  versioning_status = "Enabled"
  sse_algorithm     = "aws:kms"
  kms_master_key_id = "arn:aws:kms:us-east-1:111122223333:key/..."

  lifecycle_rules = [{
    id          = "arquivar"
    transitions = [{ days = 30, storage_class = "STANDARD_IA" }, { days = 180, storage_class = "GLACIER" }]
    noncurrent_version_expiration = { noncurrent_days = 90 }
    abort_incomplete_multipart_upload_days = 7
  }]
}
```

## Variáveis

`bucket`, `force_destroy`, `tags`, `request_payer`, `transfer_acceleration`, `object_ownership`, `acl`, `block_public_acls`, `block_public_policy`, `ignore_public_acls`, `restrict_public_buckets`, `versioning_status`, `mfa_delete`, `sse_algorithm`, `kms_master_key_id`, `bucket_key_enabled`, `object_lock_enabled`, `object_lock_default_retention`, `policy`, `logging`, `website`, `cors_rules`, `lifecycle_rules`, `replication`, `intelligent_tiering`, `metrics`, `inventory`, `eventbridge`, `lambda_notifications`, `queue_notifications`, `topic_notifications`. A descrição de cada uma está em `variables.tf`.

## Saídas

`id`, `arn`, `region`, `bucket_domain_name`, `bucket_regional_domain_name`, `hosted_zone_id`, `website_endpoint`.

## Observações

- Com `object_lock_enabled = true` o versionamento é ligado automaticamente (exigência da AWS).
- `acl` só tem efeito quando `object_ownership` não é `BucketOwnerEnforced`.
- Requer provider `hashicorp/aws` >= 5.0 e Terraform >= 1.5.
