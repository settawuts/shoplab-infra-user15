# subscription_id / tenant_id มาจาก ARM_SUBSCRIPTION_ID / ARM_TENANT_ID (lab.env), login ด้วย az login
provider "azurerm" {
  features {}
  resource_provider_registrations = "none" # ผู้เรียนมีสิทธิ์แค่ใน RG ของตัวเอง
}

locals {
  # azurerm ไม่มี default_tags: ส่ง tags ให้ทุก module (Azure Policy ยังเติม Course/Student จาก RG ให้ด้วย)
  tags = {
    Course    = "iac-lab"
    Project   = "shoplab"
    Student   = var.student_id
    Day       = "day2"
    Env       = "prod"
    ManagedBy = "terraform"
  }
}

# อ่าน token จาก env CLOUDFLARE_API_TOKEN (Codespaces secret / GitHub Actions secret)
provider "cloudflare" {}
