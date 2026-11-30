variable "student_id" {
  description = "Student ID = ชื่อ account เช่น user07 (มาจาก lab.env → TF_VAR_student_id)"
  type        = string

  validation {
    condition     = can(regex("^user(0[1-9]|[12][0-9]|3[01])$", var.student_id))
    error_message = "student_id ต้องเป็น user01-user31"
  }
}

variable "student_num" {
  description = "เลขของผู้เรียน ใช้กำหนด CIDR 10.<num>.0.0/16"
  type        = number
}

variable "resource_group_name" {
  description = "rg-shoplab-userNN (Admin สร้างไว้ และให้สิทธิ์ Contributor เฉพาะ RG นี้)"
  type        = string
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "admin_cidr" {
  type = string
}

variable "ssh_public_key" {
  type = string
}

variable "lab_domain" {
  type = string
}

variable "cloudflare_zone_id" {
  type = string
}

variable "web_count" {
  type    = number
  default = 1
}

variable "web_size" {
  type    = string
  default = "Standard_D2s_v3"
}

variable "enable_k3s" {
  type    = bool
  default = false
}

variable "k3s_size" {
  type    = string
  default = "Standard_D2s_v3"
}
