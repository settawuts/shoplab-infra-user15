variable "env" {
  type = string
  validation {
    condition     = contains(["dev", "prod"], var.env)
    error_message = "env ต้องเป็น dev หรือ prod"
  }
}

variable "student_id" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "address_space" {
  type = string
}

variable "admin_cidr" {
  type = string
}

variable "ssh_public_key" {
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

variable "k3s_channel" {
  type    = string
  default = "stable"
}

variable "lab_domain" {
  type = string
}

variable "cloudflare_zone_id" {
  type = string
}

variable "dns_proxied" {
  description = "ผ่าน Cloudflare proxy (ได้ HTTPS + ซ่อน origin IP)"
  type        = bool
  default     = true
}

variable "tags" {
  type    = map(string)
  default = {}
}
