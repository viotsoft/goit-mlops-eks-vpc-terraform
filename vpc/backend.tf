terraform {
  backend "s3" {
    bucket  = "mlops-tfstate-goit-db51e21e"
    key     = "vpc/terraform.tfstate"
    region  = "us-east-1"
    profile = "goit-terraform"

    encrypt = true
    # Блокування state через lock-файл у самому S3 (Terraform >= 1.10),
    # тому окрема DynamoDB-таблиця не потрібна.
    use_lockfile = true
  }
}
