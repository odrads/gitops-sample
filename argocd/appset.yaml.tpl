apiVersion: argoproj.io/v1alpha1
kind: ApplicationSet
metadata:
  name: demo-app
  namespace: argocd
spec:
  goTemplate: true
  goTemplateOptions: ["missingkey=error"]
  generators:
    - list:
        elements:
          - {env: dev,     branch: dev,     auto: "true"}
          - {env: staging, branch: staging, auto: "true"}   # 'staging' branch is moved to latest release-* by CI
          - {env: prod,    branch: main,    auto: "false"}  # manual sync = human gate
  template:
    metadata:
      name: 'demo-app-{{.env}}'
    spec:
      project: default
      source:
        repoURL: __REPO_URL__
        targetRevision: '{{.branch}}'
        path: 'apps/demo-app/overlays/{{.env}}'
      destination:
        server: https://kubernetes.default.svc
        namespace: 'demo-{{.env}}'
      syncPolicy:
        syncOptions: [CreateNamespace=true]
  templatePatch: |
    {{- if eq .auto "true" }}
    spec:
      syncPolicy:
        automated:
          prune: true
          selfHeal: true
    {{- end }}
