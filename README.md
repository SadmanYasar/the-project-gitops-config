# The Project — GitOps Configuration & Infrastructure Repository

This repository is the **single source of truth** for both the **cloud infrastructure (Terraform)** and the **Kubernetes desired state (Kustomize + ArgoCD)** for **The Project** (University of Helsinki *DevOps with Kubernetes*, Exercises 4.9 & 4.10).

- **Application Code Repository**: [SadmanYasar/KubernetesSubmissions](https://github.com/SadmanYasar/KubernetesSubmissions)
- **Configuration & Infrastructure Repository**: `SadmanYasar/the-project-gitops-config` (this repository)

---

## 1. End-to-End GitOps Architecture

```mermaid
flowchart LR
    subgraph CodeRepo["1. Application Code Repo (KubernetesSubmissions)"]
        Code["Go Frontend / Rust Broadcaster / Dockerfiles"]
        CI["GitHub Actions CI"]
    end

    subgraph Registry["2. Container Registry"]
        AR["Google Artifact Registry (asia-south1-docker.pkg.dev)"]
    end

    subgraph ConfigRepo["3. Config & Infra Repo (the-project-gitops-config)"]
        TF["terraform/ (GKE Cluster, IAM, GCS Bucket)"]
        Kustomize["base/ + overlays/{staging,prod}"]
        ArgoApps["argocd/applications.yaml"]
    end

    subgraph GKE["4. GKE Cluster (dwk-cluster)"]
        ArgoCD["ArgoCD Controller"]
        StagingNS["Namespace: staging"]
        ProdNS["Namespace: production"]
    end

    Code -->|"Push to main / Tag"| CI
    CI -->|"Build & Push Image"| AR
    CI -->|"Update image tag via SSH Deploy Key"| Kustomize
    TF -.->|"Provisions"| GKE
    ArgoCD -->|"Watches overlays/staging & overlays/prod"| Kustomize
    ArgoCD -->|"Auto-Sync"| StagingNS
    ArgoCD -->|"Auto-Sync"| ProdNS
```

---

## 2. Repository Structure

```text
├── README.md
├── terraform/                         # Google Cloud Infrastructure as Code (IaC)
│   ├── main.tf                        # GKE cluster & autoscaling node pool
│   ├── iam.tf                         # GCS service account & Workload Identity bindings
│   ├── storage.tf                     # GCS bucket for production DB backups
│   ├── variables.tf / outputs.tf
│   └── terraform.tfvars.example
├── argocd/
│   └── applications.yaml              # Declarative ArgoCD Application CRDs
├── base/                              # Shared Kubernetes manifests (DRY)
│   ├── kustomization.yaml
│   ├── deployment.yaml                # Frontend (the-project) & Backend (todo-backend)
│   ├── service.yaml                   # ClusterIP services
│   ├── ingress.yaml                   # GKE Ingress routing /todos, /break, /
│   ├── postgres-statefulset.yaml      # PostgreSQL StatefulSet + PVC template
│   ├── postgres-service.yaml
│   ├── persistent-volume-claim.yaml   # Shared image storage PVC
│   ├── configmap.yaml
│   ├── cronjob.yaml                   # Hourly random Wikipedia todo generator
│   └── broadcaster-deployment.yaml    # NATS -> Slack broadcaster
└── overlays/
    ├── staging/                       # Staging environment overlay
    │   ├── kustomization.yaml         # namespace: staging, image tag updated on main push
    │   └── broadcaster-patch.yaml     # Sets FORWARD_ENABLED="false" (logs only)
    └── prod/                          # Production environment overlay
        ├── kustomization.yaml         # namespace: production, image tag updated on git tag
        ├── backup-serviceaccount.yaml # Workload Identity SA for GCS backups
        └── backup-cronjob.yaml        # Daily pg_dump -> GCS bucket CronJob
```

---

## 3. Environment Differences (Staging vs. Production)

| Feature | Staging (`staging` namespace) | Production (`production` namespace) |
| :--- | :--- | :--- |
| **Deployment Trigger** | Every commit to `main` in code repo | Every Git tag pushed (e.g. `4.10`) in code repo |
| **Image Tag Pattern** | `staging-<GITHUB_SHA>` | `<GIT_TAG>` (e.g. `4.10`) |
| **Broadcaster Behavior** | `FORWARD_ENABLED="false"` — logs NATS events to stdout only; does not call Slack | `FORWARD_ENABLED="true"` — forwards NATS events to Slack via `broadcaster-secret` |
| **Database Backups** | **Disabled** (`backup-cronjob.yaml` excluded) | **Enabled** (daily `pg_dump` uploaded to GCS `dwk-todo-backups-513220`) |
| **Secrets** | `postgres-secret` applied out-of-band | `postgres-secret` & `broadcaster-secret` applied out-of-band |

---

## 4. CI/CD & Cross-Repository Authentication

1. **Code -> Image**:
   - GitHub Actions in `KubernetesSubmissions` authenticates to GCP via **Workload Identity Federation** (no static service account keys).
   - Builds and pushes images to `asia-south1-docker.pkg.dev/dwk-gke-513220/my-artifact`.
2. **CI -> Config Repo**:
   - GitHub Actions checks out this private repository using an SSH Deploy Key (`CONFIG_REPO_DEPLOY_KEY`) with write access.
   - Runs `kustomize edit set image PROJECT/IMAGE=<new_image>` in `overlays/staging` (for `main` pushes) or `overlays/prod` (for tags).
   - Commits and pushes back to `main` in `the-project-gitops-config`.
   - Because CI commits to *this* repository rather than the code repository, **infinite CI loops are eliminated by design**.
3. **Config Repo -> GKE (ArgoCD)**:
   - ArgoCD authenticates to this private repository via a Kubernetes Secret labeled `argocd.argoproj.io/secret-type: repository`.
   - Both `the-project-staging` and `the-project-production` have `automated` sync (`prune: true`, `selfHeal: true`) and `CreateNamespace=true`.

---

## 5. Infrastructure Provisioning (Terraform)

See [`terraform/README.md`](terraform/README.md) for full variable details.

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # Fill in project_id, etc.
terraform init
terraform plan
terraform apply
```
