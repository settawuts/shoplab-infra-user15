variable "name" {
  description = "ชื่อ เช่น shop-user07-day1"
  type        = string
}

variable "resource_group_name" {
  description = "RG ของผู้เรียน (rg-shoplab-userNN) ที่ Admin สร้างไว้"
  type        = string
}

variable "location" {
  type = string
}

variable "address_space" {
  description = "CIDR ของ VNet เช่น 10.7.0.0/16"
  type        = string

  validation {
    condition     = can(cidrhost(var.address_space, 0))
    error_message = "address_space ต้องเป็น CIDR ที่ถูกต้อง"
  }
}

variable "tags" {
  type    = map(string)
  default = {}
}
