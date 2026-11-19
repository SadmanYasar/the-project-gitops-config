# The Project - GitOps Configuration Repository

This repository holds the declarative Kubernetes manifests and Kustomize configurations for **The Project**, as required for **Exercise 4.10: The project, the grande finale** of the University of Helsinki DevOps with Kubernetes course.

## Architecture

- **Application Code Repository**: [SadmanYasar/KubernetesSubmissions](https://github.com/SadmanYasar/KubernetesSubmissions) (contains source code, Dockerfiles, and GitHub Actions CI pipelines).
- **Configuration Repository**: This repository (`the-project-gitops-config`), which serves as the single source of truth for the desired cluster state.
- **Continuous Delivery**: **ArgoCD** continuously monitors this repository and syncs desired state to the Google Kubernetes Engine (GKE) cluster.

## Directory Structure

```text
├── README.md
├── base/                         # Shared base manifests
│   ├── broadcaster-deployment.yaml
│   ├── configmap.yaml
│   ├── cronjob.yaml
│   ├── deployment.yaml
│   ├── ingress.yaml
│   ├── kustomization.yaml
│   ├── persistent-volume-claim.yaml
│   ├── postgres-service.yaml
│   ├── postgres-statefulset.yaml
│   ├── secret.yaml
│   └── service.yaml
└── overlays/
    ├── staging/                  # Staging overlay
    │   ├── broadcaster-patch.yaml# Logging-only broadcaster (no Slack forwarding)
    │   └── kustomization.yaml    # namespace: staging
    └── prod/                     # Production overlay
        ├── backup-cronjob.yaml   # Database backup CronJob to Google Cloud Storage
        ├── backup-serviceaccount.yaml
        └── kustomization.yaml    # namespace: production
```

## Environments

| Environment | Namespace | Sync Trigger | Broadcaster Mode | Database Backup |
| :--- | :--- | :--- | :--- | :--- |
| **Staging** | `staging` | Commits to `main` in App Repo | Logging-only | Disabled |
| **Production** | `production` | Tagged commits in App Repo | Slack Forwarding | Enabled (Daily GCS dump) |
