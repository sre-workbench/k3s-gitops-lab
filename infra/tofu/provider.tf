# The endpoint and the API token are not written here.
# They come from PROXMOX_VE_ENDPOINT and PROXMOX_VE_API_TOKEN, stored SOPS-encrypted in pve.sops.env.
# TLS is verified against the Proxmox root CA (never insecure = true).
provider "proxmox" {
  insecure = false
}
