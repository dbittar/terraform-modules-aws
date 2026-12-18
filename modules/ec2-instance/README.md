# ec2-instance

Instância **EC2 Linux** com padrões seguros: disco raiz gp3 criptografado, IMDSv2 obrigatório, sem IP público e acesso por **Session Manager** (SSM), com chave SSH opcional. A AMI mais recente do sistema escolhido (Amazon Linux 2023, Ubuntu 24.04 ou 22.04) vem dos parâmetros públicos do SSM, na arquitetura certa para o tipo (x86_64 ou ARM/Graviton, como `t4g`). A AMI não é atualizada depois da criação (`ignore_changes`), para uma alteração futura não recriar a instância.

## Uso mínimo

```hcl
module "ec2" {
  source = "git::https://github.com/dbittar/terraform-modules-aws.git//modules/ec2-instance?ref=v1.2.0"

  name               = "meuprojeto-dev-app"
  subnet_id          = "subnet-0aaa1111bbb22222c"
  security_group_ids = ["sg-0123456789abcdef0"]
  tags               = { environment = "dev" }
}
```

## Exemplo com mais opções

```hcl
module "ec2" {
  source = "git::https://github.com/dbittar/terraform-modules-aws.git//modules/ec2-instance?ref=v1.2.0"

  name           = "meuprojeto-prd-api"
  os_image       = "ubuntu-24.04"
  instance_type  = "t4g.medium"          # ARM: a AMI arm64 é escolhida sozinha
  subnet_id      = "subnet-..."
  ssh_public_key = "ssh-ed25519 AAAA... usuario@maquina"

  root_volume_size = 50
  user_data        = file("${path.module}/init.sh")
}
```

## Pontos de atenção

- **Session Manager**: a role recebe `AmazonSSMManagedInstanceCore`; a instância precisa alcançar o SSM (NAT ou VPC endpoints `ssm`, `ssmmessages`, `ec2messages`). Quem cria precisa de `iam:CreateRole`, `iam:AttachRolePolicy`, `iam:CreateInstanceProfile` e `iam:PassRole`.
- **SSH**: só a chave pública. A porta 22 precisa estar liberada no security group (por IP/CIDR conhecido).
- **IP público**: só funciona em subnet pública (rota para Internet Gateway).
- Mudar `subnet_id`, `ssh_public_key`, `root_volume_encrypted` ou `associate_public_ip_address` recria a instância; `instance_type` e tamanho do disco são alterados no lugar (a troca de tipo reinicia).

## Variáveis e saídas

Veja `variables.tf` e `outputs.tf`. Saídas: `id`, `arn`, `private_ip`, `public_ip`, `availability_zone`, `ami_id`, `key_name`, `iam_role_name`, `root_volume_id`.
