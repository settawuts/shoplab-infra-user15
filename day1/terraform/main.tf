# Day 1 · Part B: ShopLab Foundation (เขียนเองทีละขั้นตามคู่มือ)
# ชื่อทุกตัวขึ้นต้นด้วย shop-<student_id>-day1 เช่น vnet-shop-user07-day1

# TODO B.1 locals: name = "shop-${var.student_id}-day1" และ cidr = "10.<student_num>.0.0/16"

# TODO B.1 data "azurerm_resource_group" "student" อ่าน RG ของเรา (var.resource_group_name)

# TODO B.2 resource "azurerm_virtual_network" "shop"   ชื่อ vnet-<name>
# TODO B.2 resource "azurerm_subnet" "public"          ชื่อ snet-public, prefix = cidrsubnet(cidr, 8, 1)

# TODO B.3 resource "azurerm_network_security_group" "web"  ชื่อ nsg-<name>-web, rule allow-http port 80

# TODO B.4 ต่อเครื่อง (for_each = toset(var.web_names)):
#   azurerm_public_ip "web", azurerm_network_interface "web",
#   azurerm_network_interface_security_group_association "web"

# TODO B.5 resource "azurerm_linux_virtual_machine" "web" (for_each) + custom_data จาก templatefile()

# TODO B.6 resource "azurerm_dev_test_global_vm_shutdown_schedule" "web" (for_each) ปิด 1800 เวลาไทย
