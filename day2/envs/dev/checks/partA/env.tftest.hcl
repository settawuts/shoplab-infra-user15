# ตรวจ Part A แบบ mock (ไม่สร้างของจริง ไม่เสียเงิน)
#   terraform -chdir=day2/envs/dev test -test-directory=checks/partA
mock_provider "azurerm" {}
mock_provider "cloudflare" {}
variables {
  student_id          = "user07"
  student_num         = 7
  resource_group_name = "rg-shoplab-user07"
  ssh_public_key      = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGv7m7x0aT7oG0r6c8S7nQ1Zf7m3cY0cP1t3nD5n0vYb test"
  admin_cidr          = "1.2.3.4/32"
  lab_domain          = "shoplab.example"
  cloudflare_zone_id  = "z"
}
run "phase_a_web" {
  command = plan
  variables {
    web_count  = 1
    enable_k3s = false
  }
  assert {
    condition     = length(module.shop.web_public_ips) == 1 && module.shop.k3s_public_ip == null
    error_message = "phase A ต้องมี web 1 เครื่อง และไม่มี k3s"
  }
  assert {
    condition     = output.urls["storefront"] == "https://user07-dev.shoplab.example/"
    error_message = "urls.storefront ต้องเป็น https://user07-dev.<lab_domain>/ (ตรวจ name ของ cloudflare_dns_record)"
  }
  assert {
    condition     = output.urls["api"] == "https://user07-dev-api.shoplab.example/"
    error_message = "urls.api ต้องเป็น https://user07-dev-api.<lab_domain>/"
  }
}
run "phase_b_k3s" {
  command = plan
  variables {
    web_count  = 0
    enable_k3s = true
  }
  assert {
    condition     = length(module.shop.web_public_ips) == 0 && length(output.urls) == 2
    error_message = "phase B ต้องไม่มี web และยังมี DNS 2 record"
  }
}
