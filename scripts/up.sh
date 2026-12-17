#!/usr/bin/env bash
# Usage: REPO_URL=https://github.com/<you>/<repo>.git ./scripts/up.sh
set -euo pipefail
cd "$(dirname "$0")/.."
: "${REPO_URL:?Set REPO_URL to your PUBLIC git repo containing this folder}"

for b in docker kind kubectl; do command -v $b >/dev/null || { echo "missing: $b"; exit 1; }; done

kind get clusters | grep -qx gitops || kind create cluster --config kind-config.yaml
kubectl config use-context kind-gitops

kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd rollout status deploy/argocd-server --timeout=300s
kubectl -n argocd rollout status deploy/argocd-repo-server --timeout=300s
kubectl -n argocd rollout status deploy/argocd-applicationset-controller --timeout=300s

# expose UI on https://localhost:8443
kubectl -n argocd patch svc argocd-server -p \
  '{"spec":{"type":"NodePort","ports":[{"name":"https","port":443,"targetPort":8080,"nodePort":30443}]}}'

sed -e "s|__REPO_URL__|$REPO_URL|" argocd/appset.yaml.tpl | kubectl apply -f -

echo
echo "Argo CD UI : https://localhost:8443  (user: admin)"
echo -n "Password   : "; kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
echo "dev     : http://localhost:8080  (branch: dev)"
echo "staging : http://localhost:8081  (branch: staging <- latest release-*)"
echo "prod    : http://localhost:8082  (branch: main, manual sync in Argo UI)"
