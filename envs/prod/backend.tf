terraform {
  backend "s3" {
    bucket         = "demo-terraform-state-ap-south-1"
    key            = "three-tier/prod/terraform.tfstate"
    region         = "ap-south-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}
