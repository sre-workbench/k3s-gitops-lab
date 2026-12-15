# k3s-flux-gitops

A small, security-hardened Kubernetes lab built and run as code: a single-node k3s cluster on Proxmox, managed with GitOps.

Status: work in progress.

## What is in here

| Path | Purpose |
|---|---|
| `infra/tofu` | OpenTofu code that creates the lab VMs on Proxmox |
| `ansible` | OS and k3s hardening, applied as roles |
| `clusters/lab` | Flux GitOps definitions for the cluster |
| `.sops.yaml` | SOPS rules: secrets are encrypted with age before they are committed |
| `docs` | Architecture notes and recovery procedures |

## Principles

- Everything is declared in Git; the cluster follows the repository.
- No secrets in plain text: only SOPS-encrypted `*.sops.yaml` files are committed.
- No real addresses, hostnames or keys: examples use placeholders, real values stay in ignored files.
- Every change is backed up, tested and reversible.

## Signed GitOps

Changes reach the cluster only through signed commits. Flux verifies the signature of the newest commit before applying anything, reads the repository with a read-only GitHub App, and decrypts SOPS secrets with a key that exists only in the cluster and in a password manager. A secret scan of the full history runs on every push.

- [Architecture](docs/architecture.md): layers, the change path, controls and accepted limitations
- [Recovery runbook](docs/recovery.md): what to do when something breaks
