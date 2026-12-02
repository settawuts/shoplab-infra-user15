# TODO Day 2 · Part A ขั้น A.2: ส่งต่อ output ของ module ออกมา (day2/run.sh ใช้ทั้ง 3 ตัว)
#   output "urls"           = module.shop.urls
#   output "web_public_ips" = module.shop.web_public_ips
#   output "k3s_public_ip"  = module.shop.k3s_public_ip

output "urls" {
  value = { for k, v in cloudflare_dns_record.shop : k => "https://${v.name}/" }
}

output "web_public_ips" {
  value = var.web_count > 0 ? module.web[0].public_ips : {}
}

output "k3s_public_ip" {
  value = var.enable_k3s ? module.k3s[0].public_ips : {}
}