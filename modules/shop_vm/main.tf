# ShopLab VM tier: NSG + (Public IP + NIC + Linux VM + auto-shutdown) ต่อเครื่อง
locals {
  rules = { for i, k in sort(keys(var.ingress_rules)) : k => merge(var.ingress_rules[k], { priority = 100 + i * 10 }) }
  custom_data = {
    for n in var.instance_names : n => (
      var.custom_data != null ? var.custom_data :
      var.install_nginx ? templatefile("${path.module}/templates/nginx.sh.tftpl", { student_id = var.student_id, host = n, role = var.role }) :
      null
    )
  }
}

resource "azurerm_network_security_group" "this" {
  name                = "nsg-${var.name_prefix}-${var.role}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  dynamic "security_rule" {
    for_each = local.rules
    content {
      name                       = "allow-${security_rule.key}"
      priority                   = security_rule.value.priority
      direction                  = "Inbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = tostring(security_rule.value.port)
      source_address_prefix      = security_rule.value.source
      destination_address_prefix = "*"
    }
  }
}

resource "azurerm_public_ip" "this" {
  for_each            = toset(var.instance_names)
  name                = "pip-${var.name_prefix}-${each.key}"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

resource "azurerm_network_interface" "this" {
  for_each            = toset(var.instance_names)
  name                = "nic-${var.name_prefix}-${each.key}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags

  ip_configuration {
    name                          = "primary"
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.this[each.key].id
  }
}

resource "azurerm_network_interface_security_group_association" "this" {
  for_each                  = toset(var.instance_names)
  network_interface_id      = azurerm_network_interface.this[each.key].id
  network_security_group_id = azurerm_network_security_group.this.id
}

resource "azurerm_linux_virtual_machine" "this" {
  for_each = toset(var.instance_names)

  name                  = "vm-${var.name_prefix}-${each.key}"
  resource_group_name   = var.resource_group_name
  location              = var.location
  size                  = var.size
  admin_username        = var.admin_username
  network_interface_ids = [azurerm_network_interface.this[each.key].id]
  custom_data           = local.custom_data[each.key] == null ? null : base64encode(local.custom_data[each.key])
  tags                  = merge(var.tags, { Role = var.role })

  disable_password_authentication = true
  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS"
    disk_size_gb         = var.os_disk_gb
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

# ปิดเครื่องอัตโนมัติทุกเย็น (ฟรี) กันลืมเปิดทิ้งข้ามคืน
resource "azurerm_dev_test_global_vm_shutdown_schedule" "this" {
  for_each              = var.auto_shutdown_time == null ? toset([]) : toset(var.instance_names)
  virtual_machine_id    = azurerm_linux_virtual_machine.this[each.key].id
  location              = var.location
  enabled               = true
  daily_recurrence_time = var.auto_shutdown_time
  timezone              = "SE Asia Standard Time" # ปิด 18:00 เวลาไทย แม้ VM อยู่ East US
  tags                  = var.tags

  notification_settings {
    enabled = false
  }
}
