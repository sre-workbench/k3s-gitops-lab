variable "node_name" {
  type    = string
  default = "pve"
}

variable "template_id" {
  type    = number
  default = 9000
}

variable "pool_id" {
  type    = string
  default = "tofu-lab"
}

variable "datastore_id" {
  type    = string
  default = "local-lvm"
}

variable "vm_id" {
  type    = number
  default = 9100
}

variable "vm_name" {
  type    = string
  default = "lab-test-01"
}

variable "ip_cidr" {
  type        = string
  description = "VM address with prefix length (CIDR notation)"
}

variable "gateway" {
  type = string
}

variable "dns_server" {
  type = string
}

variable "admin_user" {
  type    = string
  default = "admin"
}

variable "ssh_public_key" {
  type        = string
  description = "Public key placed in the VM through cloud-init"
}

variable "enable_lab_test" {
  description = "Create the lab_test VM. Off by default, so a plan shows no changes until a test VM is wanted on purpose."
  type        = bool
  default     = false
}
