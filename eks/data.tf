# Читаємо output-и з Terraform state, створеного в папці vpc/.
# Саме через цей блок EKS-конфігурація повʼязана з VPC-конфігурацією —
# без кореневого main.tf, який викликав би ./vpc і ./eks одночасно.
data "terraform_remote_state" "vpc" {
  backend = "s3"

  config = {
    bucket  = var.tf_state_bucket
    key     = "vpc/terraform.tfstate"
    region  = var.region
    profile = var.profile
  }
}

locals {
  vpc_id          = data.terraform_remote_state.vpc.outputs.vpc_id
  public_subnets  = data.terraform_remote_state.vpc.outputs.public_subnets
  private_subnets = data.terraform_remote_state.vpc.outputs.private_subnets

  # Worker nodes розміщуємо в приватних підмережах (production-like варіант).
  # Щоб покласти їх у публічні — поміняйте на local.public_subnets.
  node_subnets = local.private_subnets
}
