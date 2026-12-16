# GitOps pull-deployment sample (kind + Argo CD)

Argo CD runs *inside* the cluster and pulls from git. You never `kubectl apply` the app yourself.

## Prereqs
docker, kind, kubectl

## Run
1. Create a **public** GitHub repo and push this whole folder to it (main branch).
2. `REPO_URL=https://github.com/<you>/<repo>.git ./scripts/up.sh`
3. Open http://localhost:8080 -> "Hello from GitOps v1"
   Argo UI: https://localhost:8443 (admin + printed password)

## See the pull loop
- Edit `apps/demo-app/configmap.yaml` (v1 -> v2), commit, push.
  Argo polls every ~3 min; click Refresh in the UI to see it right away.
  Reload localhost:8080 (nginx may need `kubectl -n demo rollout restart deploy/demo-app`
  since ConfigMap volume updates are eventually consistent).
- Change `replicas: 2` -> `4`, push -> pods scale up.
- Drift test: `kubectl -n demo scale deploy/demo-app --replicas=1`
  Argo selfHeal puts it back to what git says.
- Delete a file from the kustomization, push -> resource is pruned.

## Cleanup
./scripts/down.sh
