terraform {
  backend "s3" {
    bucket  = "mlops-tfstate-goit-db51e21e"
    key     = "eks/terraform.tfstate"
    region  = "us-east-1"
    profile = "goit-terraform"

    encrypt      = true
    use_lockfile = true
  }
}
