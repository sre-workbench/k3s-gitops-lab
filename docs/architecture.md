# Architecture

A single-host lab built to practise production habits on a small scale: everything that changes the cluster goes through Git, is signed, and is verified before it is applied.

## Layers

| Layer | What it is | Notes |
|---|---|---|
| Hypervisor | One Proxmox host | Nightly backups to a Proxmox Backup Server VM |
| Network | An OPNsense VM in front of the lab network | Internal firewall, the lab VMs sit behind it |
| Cluster | One hardened k3s VM (Debian) | Single node, secrets encrypted at rest, kernel defaults protected, no bundled ingress or service load balancer |
| GitOps | Flux, in the `flux-system` namespace | Watches `clusters/lab` in this repository |
| Secrets | SOPS with age keys | Encrypted in Git, decrypted only by Flux inside the cluster |
| Monitoring | A small script on the hypervisor | Alerts to a phone, see below |

## The change path

```mermaid
flowchart LR
  L["Laptop: signed commit"] -->|push| GH[("GitHub, private repo")]
  GH -->|"read-only GitHub App"| SC["source-controller"]
  SC -->|"verify commit signature"| KC["kustomize-controller"]
  KC -->|"decrypt with the cluster age key, then apply"| API[("k3s API")]
```

1. A change is committed on the laptop with an SSH signing key.
2. Flux fetches the repository with a read-only GitHub App. The App is installed on this repository only.
3. source-controller verifies the signature of the newest commit against a public key kept in the cluster. If verification fails, Flux keeps serving the last verified revision and the source goes not-ready.
4. kustomize-controller builds the manifests, decrypts SOPS files with the cluster age key, and applies them. Pruning is on, so removing a file from Git removes the object.

## Controls

| Control | Protects against | How it was checked |
|---|---|---|
| Signed commits verified by Flux | A push by someone without the signing key | An unsigned commit was pushed on purpose: the source went not-ready and nothing new was applied. A later signed commit recovered it |
| Read-only GitHub App, one repository | A leaked Flux credential being used to change Git | Permissions reviewed at creation |
| Pod Security `restricted` on `flux-system`, set in Git | A Flux pod gaining privileges | Applied through Git, all controllers stayed available |
| Flux controllers: non-root, read-only root filesystem, no capabilities | A compromised controller escaping its container | Audited read-only, no failures |
| SOPS with two separate age keys | One lost or leaked key exposing everything | The cluster key can not decrypt the infrastructure token file, proven by test |
| Secret scan of the full history on every push and weekly | Secrets committed by mistake | Pinned scanner with a checked checksum, history clean |
| Alerts on Flux health and on new stable versions | Silent breakage and missed security fixes | Test messages received on a phone |

## Secrets

- Two age keys exist. The laptop key encrypts everything and is the only recipient of the infrastructure token file. The cluster key is an additional recipient for Kubernetes secrets only, so the cluster can never read the infrastructure token.
- Private keys stay outside the repository, in a private folder with restricted permissions. A backup of each key belongs in a password manager.
- Kubernetes secret files are named `*.sops.yaml`. Only the `data` and `stringData` fields are encrypted, so names and namespaces stay reviewable.

## Monitoring

A script on the hypervisor checks the VMs, disk space, pending updates, Flux health and new stable releases of k3s and Flux. It reaches the cluster through the guest agent, so no cluster credential is stored on the hypervisor. Updates and reboots are applied by hand. The automation only detects and alerts.

## Accepted limitations

- GitHub branch protection is not available for a private repository on a free organisation. Compensating controls: two-factor authentication, a single organisation member, a read-only App, and signed commits verified by Flux.
- Signature verification checks the newest commit only. An unsigned commit followed by a signed one is accepted.
- The kustomize and helm controllers hold cluster-admin. This is Flux's default design.
- One node, no high availability. Recovery relies on snapshots and backups, see the recovery runbook.
