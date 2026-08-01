variable "region" {
  description = "AWS-регіон кластера (має збігатися з регіоном VPC)"
  type        = string
  default     = "us-east-1"
}

variable "profile" {
  description = "Назва профілю AWS CLI (~/.aws/credentials)"
  type        = string
  default     = "goit-terraform"
}

variable "tf_state_bucket" {
  description = "S3-бакет, у якому лежить state VPC-конфігурації"
  type        = string
  default     = "mlops-tfstate-goit-db51e21e"
}

variable "cluster_name" {
  description = "Імʼя EKS-кластера"
  type        = string
  default     = "mlops-goit-eks"
}

variable "kubernetes_version" {
  description = <<-EOT
    Версія Kubernetes для control plane.
    Береться версія зі STANDARD_SUPPORT — на версіях в EXTENDED_SUPPORT
    EKS коштує $0.60/год замість $0.10/год.
    Актуальний список: aws eks describe-cluster-versions
  EOT
  type        = string
  default     = "1.36"
}

variable "endpoint_public_access" {
  description = "Чи доступний Kubernetes API з інтернету (потрібно для kubectl з ноутбука)"
  type        = bool
  default     = true
}

variable "cpu_node_group" {
  description = <<-EOT
    Параметри node group для звичайних CPU-навантажень.
    c7i-flex.large (2 vCPU / 4 GiB) обраний тому, що він free-tier-eligible:
    на AWS-акаунтах з тарифним планом "Free" запуск інших типів інстансів
    блокується помилкою "not eligible for Free Tier" (див. README).
  EOT
  type = object({
    instance_types = list(string)
    capacity_type  = string
    min_size       = number
    max_size       = number
    desired_size   = number
    disk_size      = number
  })
  default = {
    instance_types = ["c7i-flex.large"]
    capacity_type  = "ON_DEMAND"
    min_size       = 1
    max_size       = 2
    desired_size   = 1
    disk_size      = 20
  }
}

variable "gpu_node_group" {
  description = <<-EOT
    Параметри окремої node group для GPU/ML-навантажень.
    За замовчуванням використовуються звичайні CPU-інстанси, які лише
    імітують GPU-пул (див. README): реальні g4dn/g5 інстанси на новому
    AWS-акаунті потребують збільшення квоти, коштують значно дорожче
    і не є free-tier-eligible.
    Тип інстансу навмисно відрізняється від cpu-nodes — це показує, що
    node group-и можуть мати різні характеристики під різні навантаження.
  EOT
  type = object({
    instance_types = list(string)
    capacity_type  = string
    min_size       = number
    max_size       = number
    desired_size   = number
    disk_size      = number
    ami_type       = string
  })
  default = {
    instance_types = ["t3.small"]
    capacity_type  = "ON_DEMAND"
    min_size       = 1
    max_size       = 2
    desired_size   = 1
    disk_size      = 20
    ami_type       = "AL2023_x86_64_STANDARD"
  }
}

variable "tags" {
  description = "Спільні теги для всіх ресурсів"
  type        = map(string)
  default = {
    Project     = "mlops-goit"
    Environment = "dev"
    ManagedBy   = "terraform"
  }
}
