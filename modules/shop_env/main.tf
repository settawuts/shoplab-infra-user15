# ShopLab environment = VNet + web VM (optional) + k3s VM (optional) + DNS บน Cloudflare
locals {
  name       = "shop-${var.student_id}-${var.env}"
  dns_prefix = var.env == "prod" ? var.student_id : "${var.student_id}-${var.env}"
  # DNS ชี้ไป k3s ถ้าเปิดใช้ ไม่งั้นชี้ไป web VM ตัวแรก
  origin_ip = var.enable_k3s ? module.k3s[0].public_ips["k3s"] : (
    var.web_count > 0 ? values(module.web[0].public_ips)[0] : null
  )
  has_origin = var.enable_k3s || var.web_count > 0
  records = local.has_origin ? {
    storefront = local.dns_prefix
    api        = "${local.dns_prefix}-api"
  } : {}
}

module "network" {
  source              = "../shop_network"
  name                = local.name
  resource_group_name = var.resource_group_name
  location            = var.location
  address_space       = var.address_space
  tags                = var.tags
}

module "web" {
  count  = var.web_count > 0 ? 1 : 0
  source = "../shop_vm"

  student_id          = var.student_id
  name_prefix         = local.name
  role                = "web"
  instance_names      = [for i in range(var.web_count) : "web-${substr("abcdefgh", i, 1)}"]
  size                = var.web_size
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = module.network.subnet_id
  ssh_public_key      = var.ssh_public_key
  tags                = var.tags
}

module "k3s" {
  count  = var.enable_k3s ? 1 : 0
  source = "../shop_vm"

  student_id          = var.student_id
  name_prefix         = local.name
  role                = "k3s"
  instance_names      = ["k3s"]
  size                = var.k3s_size
  resource_group_name = var.resource_group_name
  location            = var.location
  subnet_id           = module.network.subnet_id
  ssh_public_key      = var.ssh_public_key
  tags                = var.tags
  custom_data = templatefile("${path.module}/../shop_vm/templates/k3s.sh.tftpl", {
    name        = "${local.name}-k3s"
    k3s_channel = var.k3s_channel
  })
  ingress_rules = {
    ssh   = { port = 22, source = var.admin_cidr }
    k8s   = { port = 6443, source = var.admin_cidr }
    http  = { port = 80, source = "*" }
    https = { port = 443, source = "*" }
  }
}

# TODO Day 2 · Part A ขั้น A.1: resource "cloudflare_dns_record" "shop"
#   - สร้าง 1 record ต่อ 1 รายการใน local.records (for_each)  → storefront และ api
#   - zone_id = var.cloudflare_zone_id
#   - name    = "<each.value>.<var.lab_domain>"  เช่น user07-dev.<LAB_DOMAIN>
#   - type "A", content = local.origin_ip, proxied = var.dns_proxied
#   - ttl = 1 (automatic: บังคับเมื่อ proxied) และ comment = "ShopLab <student_id> <env> (terraform)"
