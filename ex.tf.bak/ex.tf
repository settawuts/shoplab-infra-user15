terraform {
  required_version = ">= 1.10" # กำหนดเวอร์ชันขั้นต่ำของ Terraform ที่ต้องใช้ ทำไมถึงต้องกำหนดเวอร์ชันขั้นต่ำ เพราะบางฟีเจอร์หรือ syntax ใหม่ ๆ อาจไม่รองรับในเวอร์ชันเก่า
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
  }
} # comment "Terraform configuration for required providers" คือตัวทำนหหน้าที่ติดต่อกับ provider ต่าง ๆ เช่น AWS, Azure, Cloudflare

provider "aws" {
  region = "us-east-1"
}

provider "azurerm" { # การตั้งค่า provider ของ Azure

  # การตั้งค่า authentication ของ Azure
  subscription_id                 = "SUBSCRIPTION_ID"
  client_id                       = "CLIENT_ID"
  client_secret                   = "CLIENT_SECRET"
  tenant_id                       = "TENANT_ID"
  resource_provider_registrations = "none" # ปิดการลงทะเบียน resource provider อัตโนมัติ
  storage_use_azuread             = true   # เข้า store ด้วย entra ID แทนการ access key

  # การตั้งค่า provider ของ Azure สำหรับ resource ต่าง ๆ เพื่อควบคุมพฤติกรรมของ resource ที่สร้างขึ้น
  features {
    resource_group {
      prevent_deletion_if_contains_resources = true # ป้องกันการลบ resource group ถ้ามี resource อยู่ภายใน
    }
    virtual_machine {
      delete_os_disk_on_deletion     = true  # ลบ OS disk เมื่อ VM ถูกลบ
      skip_shutdown_and_force_delete = false # ไม่ข้ามขั้นตอน shutdown ของ VM ก่อนลบ
    }
    managed_disk {
      expand_without_downtime = true # ขยาย managed disk โดยไม่ต้องหยุด VM
    }
    key_vault {
      purge_soft_delete_on_destroy = false # ควบคุมการลบ key vault เมื่อ resource ถูกลบ

    }
  }

}

provider "cloudflare" {
}

# การสร้าง resource group ของ Azure โดยใช้ Terraform และ กฎที่อยู่ใน provider "azurerm" ข้างต้น จะใช้การตั้งค่าต่าง ๆ ที่กำหนดใน provider เช่น การป้องกันการลบ resource group ถ้ามี resource อยู่ภายใน
resource "azurerm_resource_group" "app" { # "app" คือ ชื่อของ resource group ใน Terraform ไม่เกี่ยวกับชื่อจริงของ resource group ใน Azure
  name     = "rg-shop-dev"
  location = "East US"
  tags = {
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}

# การสร้าง virtual machine ของ Azure โดยใช้ Terraform และ กฎที่อยู่ใน provider "azurerm" ข้างต้น จะใช้การตั้งค่าต่าง ๆ ที่กำหนดใน provider เช่น การลบ OS disk เมื่อ VM ถูกลบ
resource "azurerm_linux_virtual_machine" "vm" {
  name                  = "vm-shop-dev"
  location              = azurerm_resource_group.app.location
  resource_group_name   = azurerm_resource_group.app.name
  network_interface_ids = [azurerm_network_interface.app.id] # ใส่ ID ของ network interface ที่ต้องการเชื่อมต่อกับ VM

  size = "Standard_B1s"

  admin_username = "adminuser"

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }
}

resource "azurerm_linux_virtual_machine" "web" {
  name                  = "vm-shop-${var.environment}"
  location              = azurerm_resource_group.app.location
  resource_group_name   = azurerm_resource_group.app.name
  network_interface_ids = [azurerm_network_interface.app.id] # ใส่ ID ของ network interface ที่ต้องการเชื่อมต่อกับ VM

  size = "Standard_B1s"

  admin_username = "adminuser"

  admin_ssh_key {
    username   = "adminuser"
    public_key = file("~/.ssh/id_rsa.pub")
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "UbuntuServer"
    sku       = "18.04-LTS"
    version   = "latest"
  }
  lifecycle {
    ignore_changes = [tags["LastScanned"]] # ไม่สนใจการเปลี่ยนแปลงของ os_disk
  }
}


