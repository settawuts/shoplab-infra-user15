# Day 3 · Part A ขั้น A.1: Terraform สร้างเครื่อง web + db (Ansible เป็นคนติดตั้งซอฟต์แวร์)
# ใช้ module shop_network และ shop_vm ที่ใช้มาตั้งแต่ Day 1

# TODO 1 locals: name = "shop-${var.student_id}-day3"
#                ssh  = { port = 22, source = var.admin_cidr }   (rule SSH เฉพาะ IP ของ Codespace)

# TODO 2 data "azurerm_resource_group" "student"

# TODO 3 module "network" (../../modules/shop_network) address_space = "10.<student_num>.0.0/16"

# TODO 4 module "web" (../../modules/shop_vm)
#   role = "web", instance_names = ["web"], size = "Standard_D2s_v3", install_nginx = false
#   ingress_rules = { ssh = local.ssh, http = { port = 80, source = "*" } }

# TODO 5 module "db" (../../modules/shop_vm)
#   role = "db", instance_names = ["db"], install_nginx = false
#   ingress_rules = { ssh = local.ssh, postgresql = { port = 5432, source = <address space ของ VNet> } }
#   คำใบ้: module.network มี output address_space
