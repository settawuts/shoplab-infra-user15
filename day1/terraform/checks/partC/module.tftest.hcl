# terraform test แบบ mock (ไม่สร้าง resource จริง ไม่เสียเงิน): terraform -chdir=<stack> test
mock_provider "azurerm" {
  mock_data "azurerm_resource_group" { defaults = { name = "rg-shoplab-user07" } }
}
variables {
  student_id          = "user07"
  student_num         = 7
  resource_group_name = "rg-shoplab-user07"
  ssh_public_key      = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGv7m7x0aT7oG0r6c8S7nQ1Zf7m3cY0cP1t3nD5n0vYb test"
}
run "plan" {
  command = plan
  assert {
    condition     = length(module.web.urls) == 2
    error_message = "expect 2 web VMs"
  }
  assert {
    condition     = module.network.address_space == "10.7.0.0/16"
    error_message = "cidr"
  }
}
run "deny_big_size" {
  command = plan
  variables { vm_size = "Standard_D4s_v3" }
  expect_failures = [var.vm_size]
}
