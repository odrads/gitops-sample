# GitOps pull-deployment sample (kind + Argo CD) - dev / staging / prod

Argo CD runs *inside* the cluster and pulls from git. You never `kubectl apply` the app yourself.

## Environments

| Env | Git branch | Overlay | Sync | Local URL |
|---|---|---|---|---|
| dev | `dev` | `apps/demo-app/overlays/dev` | auto | http://localhost:8080 |
| staging | `staging` (= latest `release-*`) | `apps/demo-app/overlays/staging` | auto | http://localhost:8081 |
| prod | `main` | `apps/demo-app/overlays/prod` | **manual** | http://localhost:8082 |

Flow: `dev` -> `release-x.y` -> `main` (merge via PR; protect `main` + CODEOWNERS on prod).

Argo can't follow a `release-*` glob, so `.github/workflows/staging-pointer.yml` force-moves the
`staging` branch to the highest `release-*` (version sort) on every push to a release branch.
Don't branch-protect `staging` against force pushes; never commit to it directly.

Layout: `apps/demo-app/base` holds shared manifests; each overlay only holds env differences
(namespace `demo-<env>`, replicas, page text, NodePort for kind). Keep env-specific values in overlays so branch merges stay clean.

## Prereqs
docker, kind, kubectl

## Run
1. Push this folder to a **public** GitHub repo, then create the branches:
   `git branch dev main && git push -u origin main dev`
   (`staging` appears after the first `release-*` push; to bootstrap: `git branch release-0.1 main && git push -u origin release-0.1`)
2. `REPO_URL=https://github.com/<you>/<repo>.git ./scripts/up.sh` (must be HTTPS, not the SSH remote)
3. Open the three URLs above. Argo UI: https://localhost:8443 (admin + printed password).
   Prod shows OutOfSync until you click Sync.

## Try it
- Edit `overlays/dev/patch-config.yaml` on `dev`, push -> dev updates.
- Merge `dev` into a new `release-0.2` -> CI moves `staging` -> staging updates.
- Merge the release into `main` -> prod shows OutOfSync -> review diff, Sync.
- Drift test: `kubectl -n demo-dev scale deploy/demo-app --replicas=3` -> selfHeal reverts it (dev/staging).

## Cleanup
./scripts/down.sh

Note: kind port mappings can't change on an existing cluster. If you had the old `gitops` cluster, run `./scripts/down.sh` first.
