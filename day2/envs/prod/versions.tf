terraform {
  required_version = ">= 1.10"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.20, < 5.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
  }

  # resource_group_name / storage_account_name / container_name / key ส่งผ่าน -backend-config (scripts/lib.sh: tf_init)
  # ล็อก state ด้วย blob lease อัตโนมัติ, ใช้สิทธิ์ Entra ID แทน access key
  backend "azurerm" {
    use_azuread_auth = true
  }
}
