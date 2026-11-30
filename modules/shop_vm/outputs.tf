output "public_ips" {
  value = { for k, v in azurerm_public_ip.this : k => v.ip_address }
}

output "private_ips" {
  value = { for k, v in azurerm_network_interface.this : k => v.private_ip_address }
}

output "urls" {
  value = { for k, v in azurerm_public_ip.this : k => "http://${v.ip_address}/" }
}
