# ตรวจ Part A แบบ mock (ไม่สร้างของจริง ไม่เสียเงิน)
#   terraform -chdir=day3/terraform test -test-directory=checks/partA
mock_provider "azurerm" {
  mock_data "azurerm_resource_group" { defaults = { name = "rg-shoplab-user07" } }
}
variables {
  student_id          = "user07"
  student_num         = 7
  resource_group_name = "rg-shoplab-user07"
  ssh_public_key      = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGv7m7x0aT7oG0r6c8S7nQ1Zf7m3cY0cP1t3nD5n0vYb test"
  admin_cidr          = "1.2.3.4/32"
}
run "provision" {
  command = plan
  assert {
    condition     = module.network.address_space == "10.7.0.0/16"
    error_message = "VNet ของ user07 ต้องเป็น 10.7.0.0/16"
  }
  assert {
    condition     = length(module.web.public_ips) == 1 && length(module.db.public_ips) == 1
    error_message = "ต้องมีเครื่อง web 1 และ db 1 (instance_names = [\"web\"] / [\"db\"])"
  }
}
