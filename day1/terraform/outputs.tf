# Day 1 · Part B ขั้น B.7
# TODO: output "web_urls" = map ชื่อเครื่อง => "http://<public ip>/" (day1/run.sh ใช้ทดสอบหน้าเว็บ)
# TODO: output "vnet_id"

output "web_urls" {
  value = { for k, ip in azurerm_public_ip.web : k => "http://${ip.ip_address}/" }
}

output "vnet_id" {
  value = azurerm_virtual_network.shop.id
}