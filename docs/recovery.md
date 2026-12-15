# Recovery runbook

Commands assume `kubectl` and `flux` are configured for the lab cluster. Nothing here needs an address or a secret typed into a chat or a ticket.

## Rules that prevent most disasters

- Take a VM snapshot before any cluster change that is not purely a Git commit.
- Never delete the `flux-system` Kustomization. Pruning is on, so Flux would remove its own controllers. To remove Flux use `flux uninstall`, or roll the VM back to a snapshot.
- Never push a secret in plain text. If it happens, rotate the secret first, then clean up.

## Flux stopped reconciling

1. Look: `flux get sources git -A` and `flux get kustomizations -A`.
2. Source not ready with a signature error: the newest commit is unsigned or signed with an unknown key. Push a signed commit on top, or revert the bad one with a signed revert.
3. Kustomization not ready with a decryption error: check the `sops-age` secret exists in `flux-system` and still matches the key backup.
4. Break-glass if the decryption setting itself is the problem: remove `spec.decryption` from the Flux Kustomization with a JSON patch, then fix it through Git.

## An unsigned or wrong commit reached the repository

Flux keeps the last verified revision, so the cluster is not affected. Push a signed commit that fixes or reverts it. History is not rewritten, an unsigned commit stays visible as an audit trail.

## Lost the laptop age key

The infrastructure token file can only be decrypted with that key. Restore the key from the password manager backup. If there is no backup, the encrypted file is unrecoverable: create a new token on the hypervisor, create a new key, re-encrypt, and remove the old token.

## Lost the cluster age key

Kubernetes secrets in Git can still be decrypted with the laptop key. Create a new cluster key, add it as a recipient, re-encrypt the Kubernetes secret files with `sops updatekeys`, replace the `sops-age` secret, and back the new key up. Remove the old key from the recipients.

## Rebuild the cluster VM

1. Restore the VM from the latest backup, or roll back to a snapshot if the problem is recent.
2. If the cluster has to be rebuilt from nothing: install k3s with the saved configuration, create the `sops-age` secret from the key backup, create the Flux credential secrets, install Flux, and let it reconcile from Git. Everything declared in `clusters/lab` comes back.
3. Check: Flux sources and kustomizations are ready, signature verification is True, and the monitoring script reports healthy.

## After rebuilding the VM template

Re-add the access rule that lets the infrastructure automation clone from the template. It is lost when the template is recreated.

## Credentials with an expiry

The infrastructure API token expires. A reminder is set well before the date. Create the new token, update the encrypted file, commit, and delete the old token.

## Updates and upgrades

Upgrades are manual. Snapshot the VM first, upgrade, then check node ready, Flux ready, and the monitoring script. Roll back from the snapshot if anything fails. Delete old snapshots after about a week.
