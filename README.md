# terraform-modules-aws

Repositório de módulos Terraform reutilizáveis para AWS.

## Módulos

| Módulo | Descrição |
|--------|-----------|
| [s3-bucket](modules/s3-bucket) | Bucket S3 com todas as configurações, padrões da AWS |
| [efs](modules/efs) | Elastic File System (EFS) com mount targets, access points, ciclo de vida, backup e replicação |
| [ec2-instance](modules/ec2-instance) | Instância EC2 Linux com disco criptografado, IMDSv2, Session Manager e chave SSH opcional |

## Como consumir

Referencie o módulo por tag Git (versões imutáveis):

```hcl
module "bucket" {
  source = "git::https://github.com/dbittar/terraform-modules-aws.git//modules/s3-bucket?ref=v1.0.0"
  bucket = "meu-bucket"
}
```

## Versionamento

Siga [SemVer](https://semver.org/lang/pt-BR/) e publique tags (`v1.0.0`, ...):

```bash
git tag v1.0.0
git push origin v1.0.0
```
