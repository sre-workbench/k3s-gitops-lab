output "vm_id" {
  value = one(proxmox_virtual_environment_vm.lab_test[*].vm_id)
}
