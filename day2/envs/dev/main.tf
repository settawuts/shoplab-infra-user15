# Day 2 · Part A ขั้น A.2: envs/dev เรียก module shop_env (ไม่มี resource เองเลย)
# TODO: module "shop" source = "../../../modules/shop_env"
#   ส่งค่าให้ครบตาม variables ของ module: env = "dev", student_id, resource_group_name, location,
#   address_space = "10.<student_num>.0.0/16", admin_cidr, ssh_public_key,
#   web_count, web_size, enable_k3s, k3s_size, lab_domain, cloudflare_zone_id, tags = local.tags
# หลังเขียนเสร็จรัน: terraform -chdir=day2/envs/dev get   (ติดตั้ง module)
