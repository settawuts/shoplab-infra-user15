variable "student_id" {
  type = string
}

variable "name_prefix" {
  description = "Prefix ของชื่อ resource เช่น shop-user07-day1"
  type        = string
}

variable "role" {
  description = "Tag Role (web / db / k3s) ใช้โดย Ansible dynamic inventory"
  type        = string
  default     = "web"
}

variable "instance_names" {
  type    = list(string)
  default = ["web-a", "web-b"]
}

variable "size" {
  type    = string
  default = "Standard_D2s_v3"

  validation {
    condition     = contains(["Standard_D2s_v3"], var.size)
    error_message = "Lab อนุญาตเฉพาะ Standard_D2s_v3 (คุมค่าใช้จ่าย)"
  }
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "ingress_rules" {
  description = "map ของ rule ชื่อ => { port, source } (source = CIDR หรือ \"*\")"
  type = map(object({
    port   = number
    source = string
  }))
  default = {
    http = { port = 80, source = "*" }
  }
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "ssh_public_key" {
  type = string
}

variable "install_nginx" {
  description = "ใช้ cloud-init ติดตั้ง nginx + หน้า ShopLab (Day 1/2)"
  type        = bool
  default     = true
}

variable "custom_data" {
  description = "script cloud-init เอง (ถ้าไม่ใช่ null จะใช้แทน install_nginx)"
  type        = string
  default     = null
}

variable "os_disk_gb" {
  type    = number
  default = 30
}

variable "auto_shutdown_time" {
  description = "เวลาปิดเครื่องอัตโนมัติ (HHMM, เวลาไทย) หรือ null เพื่อปิดฟีเจอร์"
  type        = string
  default     = "1800"
}

variable "tags" {
  type    = map(string)
  default = {}
}
