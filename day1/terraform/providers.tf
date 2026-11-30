# Day 1 · Part A ขั้น A.3: ตั้งค่า provider และ tags กลาง
# TODO 1: provider "azurerm" ต้องมี features {} และ resource_provider_registrations = "none"
#         (ไม่ต้องใส่ subscription_id / tenant_id: azurerm อ่านจาก ARM_SUBSCRIPTION_ID / ARM_TENANT_ID ที่ lab.env ตั้งให้)
# TODO 2: locals { tags = { ... } } มี Course = "iac-lab", Project = "shoplab", Student = var.student_id,
#         Day = "day1", ManagedBy = "terraform"
