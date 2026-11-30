# ตรวจ Part B แบบ mock (ไม่สร้างของจริง ไม่เสียเงิน ไม่ต้อง login Azure)
#   terraform -chdir=day1/terraform test -test-directory=checks/partB
mock_provider "azurerm" {
  mock_data "azurerm_resource_group" { defaults = { name = "rg-shoplab-user07" } }
}
variables {
  student_id          = "user07"
  student_num         = 7
  resource_group_name = "rg-shoplab-user07"
  ssh_public_key      = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGv7m7x0aT7oG0r6c8S7nQ1Zf7m3cY0cP1t3nD5n0vYb test"
}
run "network" {
  command = plan
  assert {
    condition     = azurerm_virtual_network.shop.name == "vnet-shop-user07-day1"
    error_message = "ชื่อ VNet ต้องเป็น vnet-shop-user07-day1 (ใช้ local.name)"
  }
  assert {
    condition     = contains(azurerm_virtual_network.shop.address_space, "10.7.0.0/16")
    error_message = "address_space ของ user07 ต้องเป็น 10.7.0.0/16"
  }
  assert {
    condition     = azurerm_subnet.public.address_prefixes[0] == "10.7.1.0/24"
    error_message = "subnet ต้องเป็น 10.7.1.0/24 (cidrsubnet(cidr, 8, 1))"
  }
}
run "nsg" {
  command = plan
  assert {
    condition     = azurerm_network_security_group.web.name == "nsg-shop-user07-day1-web"
    error_message = "ชื่อ NSG ต้องเป็น nsg-shop-user07-day1-web"
  }
  assert {
    condition     = one([for r in azurerm_network_security_group.web.security_rule : r.destination_port_range if r.name == "allow-http"]) == "80"
    error_message = "ต้องมี rule ชื่อ allow-http เปิด port 80"
  }
}
run "web" {
  command = plan
  assert {
    condition     = toset(keys(azurerm_linux_virtual_machine.web)) == toset(["web-a", "web-b"])
    error_message = "ต้องมี VM web-a และ web-b (for_each = toset(var.web_names))"
  }
  assert {
    condition     = azurerm_linux_virtual_machine.web["web-a"].name == "vm-shop-user07-day1-web-a"
    error_message = "ชื่อ VM ต้องเป็น vm-shop-user07-day1-web-a"
  }
  assert {
    condition     = azurerm_linux_virtual_machine.web["web-a"].size == "Standard_D2s_v3"
    error_message = "size ต้องมาจาก var.vm_size"
  }
  assert {
    condition     = azurerm_linux_virtual_machine.web["web-a"].tags["Role"] == "web"
    error_message = "VM ต้องมี tag Role = web"
  }
  assert {
    condition     = strcontains(base64decode(azurerm_linux_virtual_machine.web["web-a"].custom_data), "user07")
    error_message = "custom_data ต้องมาจาก templatefile(nginx.sh.tftpl) แล้ว base64encode"
  }
  assert {
    condition     = length(azurerm_dev_test_global_vm_shutdown_schedule.web) == 2
    error_message = "ต้องมีตารางปิดเครื่องครบ 2 เครื่อง"
  }
  assert {
    condition     = length(output.web_urls) == 2
    error_message = "output web_urls ต้องมี 2 รายการ"
  }
}
