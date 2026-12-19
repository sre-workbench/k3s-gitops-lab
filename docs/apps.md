# Apps

## podinfo (first app, both clusters)

The same manifests in `apps/podinfo/` run on the lab cluster and on AKS. Each cluster has
a small Flux `Kustomization` in `clusters/<cluster>/apps/podinfo.yaml` that points at them,
so a change is one signed commit, verified by Flux before either cluster applies it.

| Control | How |
|---|---|
| Pod Security | Namespace enforces the `restricted` profile (audit and warn too) |
| Non-root | `runAsNonRoot`, fixed UID/GID, no privilege escalation, all capabilities dropped |
| Filesystem | Read-only root filesystem; only `/data` and `/tmp` are small `emptyDir` volumes |
| Kernel | `seccompProfile: RuntimeDefault` |
| API access | No service account token mounted |
| Network | Default deny in and out; podinfo accepts HTTP only from pods labelled `podinfo-client: "true"`, and those may only reach podinfo and cluster DNS |
| Supply chain | Image pinned by tag and digest, so a re-pushed tag can't change what runs |
| Availability | 2 replicas, `maxUnavailable: 0`, PodDisruptionBudget `minAvailable: 1` |
| Resources | Requests and limits on CPU and memory |

### Test that proves the network policy is enforced

Two short-lived test pods run in the namespace, and each tries up to 10 times over about
30 seconds. The one labelled as a client must get HTTP 200; the unlabelled one must be
refused on every try. A policy that is written but not enforced would let both through, so
the blocked result is the evidence.

Result on the lab cluster: client `try1=000 try2=200`, stranger `000` on all 10 tries.
A privileged pod is refused by Pod Security, and Flux stays healthy.

## Lessons learned

| What happened | Cause | Fix |
|---|---|---|
| The pods ran, but never became Ready | Exec probes called `./podcli`, which is not at that path in the image (`stat ./podcli: no such file or directory`) | HTTP probes (`httpGet` on `/healthz` and `/readyz`): nothing runs inside the container, and nothing depends on the image layout |
| The labelled client was refused on its first call and got 200 two seconds later | k3s's built-in policy engine adds a new pod's address to the allow list shortly after the pod starts, so a client that calls at once can be refused for a moment | Clients retry; the test retries up to 10 times, and the unlabelled pod must be refused on all 10 |
| A check rejected the rendered image `podinfo:6.17.0@sha256:...` | kustomize keeps the tag next to the digest | Accept both forms; the runtime pulls by digest either way |

### Remove

Revert the commit that added the app. Flux prunes the namespace and everything in it.
