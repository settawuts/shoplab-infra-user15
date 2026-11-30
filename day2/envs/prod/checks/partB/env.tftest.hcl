# ตรวจ Part B แบบ mock (ไม่สร้างของจริง ไม่เสียเงิน)
#   terraform -chdir=day2/envs/prod test -test-directory=checks/partB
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
run "prod" {
  command = plan
  variables {
    web_count  = 2
    enable_k3s = true
  }
  assert {
    condition     = length(module.shop.web_public_ips) == 2
    error_message = "prod.tfvars: web 2 เครื่อง + k3s"
  }
  assert {
    condition     = output.urls["storefront"] == "https://user07.shoplab.example/"
    error_message = "prod ต้องใช้ชื่อ user07.<lab_domain> (env = \"prod\")"
  }
}
