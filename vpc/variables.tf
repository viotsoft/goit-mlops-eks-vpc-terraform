variable "region" {
  description = "AWS-регіон, у якому створюється VPC"
  type        = string
  default     = "us-east-1"
}

variable "profile" {
  description = "Назва профілю AWS CLI (~/.aws/credentials)"
  type        = string
  default     = "goit-terraform"
}

variable "project_name" {
  description = "Загальний префікс для імен ресурсів"
  type        = string
  default     = "mlops-goit"
}

variable "cluster_name" {
  description = "Імʼя майбутнього EKS-кластера (використовується у тегах підмереж)"
  type        = string
  default     = "mlops-goit-eks"
}

variable "vpc_cidr" {
  description = "CIDR-блок VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "azs" {
  description = "Список availability zones"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "public_subnets" {
  description = "CIDR-блоки публічних підмереж"
  type        = list(string)
  default     = ["10.0.101.0/24", "10.0.102.0/24", "10.0.103.0/24"]
}

variable "private_subnets" {
  description = "CIDR-блоки приватних підмереж"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "single_nat_gateway" {
  description = "Один NAT gateway на всю VPC (дешевше) замість одного на кожну AZ"
  type        = bool
  default     = true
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
