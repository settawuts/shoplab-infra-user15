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


locals {
  name = "shop-${var.student_id}-day1"
  cidr = "10.${var.student_num}.0.0/16"


}

data "azurerm_resource_group" "student" {
  name = var.resource_group_name
}

resource "azurerm_virtual_network" "shop" {
  name                = "vnet-${local.name}"
  resource_group_name = data.azurerm_resource_group.student.name
  location            = var.location
  address_space       = [local.cidr]
  tags                = local.tags
}

resource "azurerm_subnet" "public" {
  name                 = "snet-public"
  resource_group_name  = data.azurerm_resource_group.student.name
  virtual_network_name = azurerm_virtual_network.shop.name
  address_prefixes     = [cidrsubnet(local.cidr, 8, 1)]
}



resource "azurerm_network_security_group" "web" {
  name                = "nsg-${local.name}-web"
  resource_group_name = data.azurerm_resource_group.student.name
  location            = var.location
  tags                = local.tags

  security_rule {
    name                       = "allow-http"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_public_ip" "web" {

  for_each = toset(var.web_names)

  name                = "pip-${local.name}-${each.key}"
  resource_group_name = data.azurerm_resource_group.student.name
  location            = var.location
  allocation_method   = "Static"
  tags                = local.tags
}

# nic ทุก nic ต้องมี public ip และเชื่อมกับ subnet ที่สร้างไว้
resource "azurerm_network_interface" "web" {
  for_each            = toset(var.web_names)
  name                = "nic-${local.name}-${each.key}"
  resource_group_name = data.azurerm_resource_group.student.name
  location            = var.location
  tags                = local.tags

  ip_configuration {
    name                          = "primary"
    subnet_id                     = azurerm_subnet.public.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.web[each.key].id
  }
}

resource "azurerm_network_interface_security_group_association" "web" {
  for_each                  = toset(var.web_names)
  network_interface_id      = azurerm_network_interface.web[each.key].id
  network_security_group_id = azurerm_network_security_group.web.id
}


resource "azurerm_linux_virtual_machine" "web" {
  for_each            = toset(var.web_names)
  name                = "vm-${local.name}-${each.key}"
  resource_group_name = data.azurerm_resource_group.student.name
  location            = var.location
  size                = var.vm_size
  admin_username      = "adminuser"
  network_interface_ids = [
    azurerm_network_interface.web[each.key].id
  ]
  tags = merge(local.tags, { Role = "web" })
  custom_data = base64encode(templatefile("${path.module}/../../modules/shop_vm/templates/nginx.sh.tftpl", {
    student_id = var.student_id
    host       = each.key
    role       = "web"
  }))

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = 30
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
  disable_password_authentication = true
  admin_ssh_key {
    username   = "adminuser"
    public_key = var.ssh_public_key
  }
}


# policy to shut down VMs at a specific time at 18:00
resource "azurerm_dev_test_global_vm_shutdown_schedule" "web" {
  for_each              = toset(var.web_names)
  virtual_machine_id    = azurerm_linux_virtual_machine.web[each.key].id
  location              = var.location
  tags                  = local.tags
  enabled               = true
  daily_recurrence_time = "1800"
  timezone              = "SE Asia Standard Time"

  notification_settings {
    enabled = false
  }

}

# schedule to shut down VMs at 18:00 UTC daily

# resource "azurerm_dev_test_global_start_schedule" "web" {
#   for_each = toset(var.web_names)
#   name                = "aa-${local.name}-${each.key}"
#   resource_group_name = data.azurerm_resource_group.student.name
#   location            = var.location
#   sku_name            = "Basic"
#   tags                = local.tags
#   enabled = true
#   daily_recurrence {
#     time = "1800"
#   }
#   time_zone = "SE Asia Standard Time"

#   notification_settings {
#     enabled = false
#   }
# }