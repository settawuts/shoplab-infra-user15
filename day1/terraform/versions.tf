# Day 1 · Part A ขั้น A.2: เขียน terraform block ในไฟล์นี้
# TODO 1: required_version อย่างน้อย 1.10
# TODO 2: required_providers → azurerm จาก "hashicorp/azurerm" เวอร์ชัน ">= 4.20, < 5.0"
# TODO 3: backend "azurerm" ที่ใช้สิทธิ์ Entra ID (use_azuread_auth = true)
#         ค่าอื่นของ backend (storage account, container, key) day1/setup.sh ส่งให้ตอน init ไม่ต้องเขียนในไฟล์


terraform {
  required_version = ">= 1.10"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 4.20, < 5.0"
    }
  }

  backend "azurerm" {
    use_azuread_auth = true
  }
}