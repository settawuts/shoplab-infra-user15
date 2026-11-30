terraform {
  required_version = ">= 1.10"

  required_providers {
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.17"
    }
  }

  backend "azurerm" {
    use_azuread_auth = true
  }
}

provider "helm" {
  kubernetes {
    config_path = var.kubeconfig
  }
}
