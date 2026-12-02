variable "student_id" {
  description = "Student ID = ชื่อ account เช่น user07 (มาจาก lab.env → TF_VAR_student_id)"
  type        = string

  validation {
    condition     = can(regex("^user(0[1-9]|[12][0-9]|3[01])$", var.student_id))
    error_message = "student_id ต้องเป็น user01-user31"
  }
}


# เลขของผู้เรียน ใช้กำหนด CIDR 10.<num>.0.0/16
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

variable "vm_size" {
  type    = string
  default = "Standard_D2s_v3"

  # TODO Part C ขั้น C.1: เพิ่ม validation ให้รับเฉพาะ "Standard_D2s_v3"
}

variable "web_names" {
  type    = list(string)
  default = ["web-a", "web-b"]
}

variable "ssh_public_key" {
  description = "Azure Linux VM ต้องมี SSH key (Day 1 ไม่เปิด port 22)"
  type        = string
}
