# TODO Day 2 · Part A ขั้น A.1: output "urls" = map เช่น { storefront = "https://user07-dev.<LAB_DOMAIN>/", api = "https://..." }
#   ใช้ for expression วนบน cloudflare_dns_record.shop

output "web_public_ips" {
  value = var.web_count > 0 ? module.web[0].public_ips : {}
}

output "k3s_public_ip" {
  value = var.enable_k3s ? module.k3s[0].public_ips["k3s"] : null
}
