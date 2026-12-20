# A throwaway test VM, cloned from the Debian cloud template, to prove the whole path works.
resource "proxmox_virtual_environment_vm" "lab_test" {
  count = var.enable_lab_test ? 1 : 0 # opt-in: the plan stays clean until a test VM is wanted

  name      = var.vm_name
  node_name = var.node_name
  vm_id     = var.vm_id
  pool_id   = var.pool_id
  tags      = ["tofu", "test"]

  clone {
    vm_id        = var.template_id
    full         = true
    datastore_id = var.datastore_id
  }

  agent {
    enabled = true
    timeout = "5m"
  }

  cpu {
    cores = 1
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = 1024
  }

  disk {
    datastore_id = var.datastore_id
    interface    = "scsi0"
    size         = 8
    discard      = "on"
    iothread     = true
    ssd          = true
  }

  initialization {
    datastore_id = var.datastore_id

    ip_config {
      ipv4 {
        address = var.ip_cidr
        gateway = var.gateway
      }
    }

    dns {
      servers = [var.dns_server]
    }

    user_account {
      username = var.admin_user
      keys     = [var.ssh_public_key]
    }
  }

  stop_on_destroy = true
}
