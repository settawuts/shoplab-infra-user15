output "vnet_id" {
  value = azurerm_virtual_network.this.id
}

output "address_space" {
  value = var.address_space
}

output "subnet_id" {
  value = azurerm_subnet.public.id
}
