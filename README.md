# Canary GitOps Platform: Progressive Delivery for a Containerized Voting Application

[![GitHub repository](https://img.shields.io/badge/GitHub-canary--gitops-181717?logo=github&logoColor=white)](https://github.com/Emmy-github-webdev/canary-gitops)
[![Docker](https://img.shields.io/badge/Docker-Containers-2496ED?logo=docker&logoColor=white)](https://www.docker.com/)
[![Kubernetes](https://img.shields.io/badge/Kubernetes-Orchestration-326CE5?logo=kubernetes&logoColor=white)](https://kubernetes.io/)
[![Helm](https://img.shields.io/badge/Helm-Packaging-0F1689?logo=helm&logoColor=white)](https://helm.sh/)
[![Argo CD](https://img.shields.io/badge/Argo-CD-EF7B4D?logo=argo&logoColor=white)](https://argoproj.github.io/cd/)
[![Argo Rollouts](https://img.shields.io/badge/Argo-Rollouts-EF7B4D?logo=argo&logoColor=white)](https://argoproj.github.io/rollouts/)
[![Traefik](https://img.shields.io/badge/Traefik-Gateway-24A1C1?logo=traefikproxy&logoColor=white)](https://traefik.io/traefik/)
[![Gateway API](https://img.shields.io/badge/Kubernetes-Gateway%20API-326CE5?logo=kubernetes&logoColor=white)](https://gateway-api.sigs.k8s.io/)
[![Prometheus](https://img.shields.io/badge/Prometheus-Monitoring-E6522C?logo=prometheus&logoColor=white)](https://prometheus.io/)

## Overview

This project demonstrates a production-style GitOps workflow for a multi-service voting application. Application configuration is stored in Git, Argo CD continuously reconciles it with Kubernetes, Argo Rollouts releases the application progressively, and Prometheus supplies metrics that decide whether a rollout continues or rolls back.

The implementation combines infrastructure, deployment automation, application telemetry, and traffic management into one reproducible system:

- Developers update container images or Helm values.
- Argo CD detects the desired state in this repository.
- Argo Rollouts creates stable and canary replicas.
- Traefik and the Kubernetes Gateway API route a configurable percentage of traffic to the canary.
- Prometheus evaluates an HTTP success-rate query.
- A healthy rollout advances through 20%, 40%, and 80% traffic; an unhealthy rollout is stopped and traffic returns to the stable version.

### Key outcomes

- Declarative infrastructure and application deployment
- Automated drift detection and reconciliation through Argo CD
- Risk-reduced releases through staged canary traffic
- Metrics-based promotion and rollback
- Repeatable local setup on Kubernetes
- Clear separation of application code, Helm configuration, and Argo CD ownership

## Prerequisites

The following tools are required:

| Tool | Recommended role | Why it is needed |
|---|---|---|
| Docker Desktop or Docker Engine | Container runtime | Builds, runs, and stores application images |
| Minikube | Local Kubernetes cluster | Provides a practical local environment for testing Kubernetes behavior |
| kubectl | Kubernetes CLI | Applies manifests and inspects workloads |
| Helm | Kubernetes package manager | Installs platform components and manages application charts |
| Git | Source control | Stores the desired state and provides GitOps reconciliation |
| Argo CD | Continuous delivery controller | Reconciles Git with Kubernetes |
| Argo Rollouts | Progressive delivery controller | Executes canary steps and analysis |
| Traefik | Gateway and proxy | Implements HTTP traffic routing for the Kubernetes Gateway API |
| Kubernetes Gateway API | Traffic-routing API | Describes HTTP routes and stable/canary backend services |
| Prometheus | Metrics platform | Measures request success and provides rollout analysis data |
| Bash or PowerShell | Local automation | Runs setup and traffic-generation scripts |
| curl | HTTP client | Generates test traffic and checks HTTP responses |

Recommended local resources:

- 4 CPU cores
- 8 GB RAM
- At least 20 GB free disk space

## Repository structure

```text
canary-gitops/
|-- application/
|   |-- vote/        # Flask vote frontend and Prometheus metrics
|   |-- result/      # Result application
|   |-- worker/      # Vote-processing worker
|-- gitops/
|   |-- argocd/      # Argo CD root and child Applications
|   |-- helm/        # Helm charts and environment values
|   |-- infrastructure/
|       |-- traefik/
|       `-- gateway/
|-- scripts/
|   `-- generate-vote-traffic.sh
|-- README.md
`-- document.md
```

## Architecture

```mermaid
flowchart LR
    DEV[Developer] -->|Push image or config| GIT[(Git Repository)]
    GIT --> ARGOCD[Argo CD]

    ARGOCD -->|Reconcile Helm manifests| ARGOROLL[Argo Rollouts]
    ARGOROLL -->|Manage replicas| STABLE[Stable Pods]
    ARGOROLL -->|Manage replicas| CANARY[Canary Pods]

    CLIENT[Browser or Traffic Script] --> TRAEFIK[Traefik Gateway]
    TRAEFIK --> ROUTE[HTTPRoute]
    ROUTE -->|Stable service| STABLE
    ROUTE -->|Canary service| CANARY

    STABLE --> REDIS[(Redis)]
    CANARY --> REDIS
    REDIS --> WORKER[Worker]
    WORKER --> POSTGRES[(PostgreSQL)]

    PROM[Prometheus] --> QUERY[Success-rate AnalysisTemplate]
    QUERY --> ARGOROLL

    ARGOROLL -->|Success| PROMOTE[Advance 20 to 40 to 80 percent]
    ARGOROLL -->|Failure| ROLLBACK[Abort and restore stable]
```

### Deployment flow

1. The application image is built and pushed to a container registry.
2. The Helm values in Git are updated with the new image tag.
3. The Argo CD root Application discovers the child Application manifests.
4. Each child Application renders a Helm chart and reconciles it with Kubernetes.
5. Argo Rollouts creates stable and canary replicas for configured services.
6. The Gateway API plugin updates HTTPRoute backend weights during rollout steps.
7. Prometheus evaluates the success condition every 30 seconds.
8. A successful rollout is promoted; a failed rollout is aborted.

### Rollout strategy

The vote rollout is designed to minimize risk:

| Stage | Canary traffic | Pause |
|---:|---:|---|
| 1 | 20% | 2 minutes |
| 2 | 40% | 2 minutes |
| 3 | 80% | 2 minutes |

Analysis begins at rollout step 2. The `vote-success-rate` template runs for five measurements, with a maximum of two failures, and requires 95% of HTTP requests to be successful.

The query used for this decision is based on the HTTP request duration metric exposed by the vote application:

```promql
sum(rate(http_request_duration_seconds_count{code!~"5.."}[5m]))
/
clamp_min(sum(rate(http_request_duration_seconds_count{}[5m])), 0.001)
```

This compares non-5xx responses with all observed responses.

## Tool selection and responsibility

| Tool or technology | Function in this project | Why it was selected |
|---|---|---|
| Docker | Builds reproducible application images | Encapsulates dependencies and runtime configuration consistently |
| Python and Flask | Implements the vote frontend | Provides a lightweight service that is straightforward to extend and instrument |
| Gunicorn | Runs the Flask application in containers | Production-style process management and multiple workers |
| Redis | Receives and queues votes | Decouples vote submission from downstream processing |
| PostgreSQL | Persists final vote data | Provides durable relational storage |
| Kubernetes | Runs application and platform workloads | Supplies scheduling, service discovery, health, scaling, and declarative APIs |
| Helm | Packages Kubernetes resources | Makes image tags, replica counts, namespaces, and services configurable |
| Argo CD | Deploys resources from Git | Implements GitOps reconciliation and visible deployment status |
| Argo Rollouts | Controls canary progression | Supports weighted traffic, pauses, analysis, promotion, and rollback |
| Kubernetes Gateway API | Defines application routing | Provides a portable and declarative traffic-routing interface |
| Gateway API Rollouts Plugin | Updates route weights for Argo Rollouts | Connects rollout steps to HTTPRoute backend weights |
| Traefik | Routes external traffic | Implements the Gateway API and exposes local HTTP endpoints |
| Prometheus | Collects and evaluates application metrics | Enables objective rollout decisions instead of time-only checks |
| Prometheus client library | Exposes application metrics | Supplies the request-duration and status-code data used by analysis |
| Docker Hub | Hosts container images | Central registry for versioned application images |
| Bash traffic generator | Creates continuous test load | Makes rollout behavior observable under repeatable request traffic |

## Setup

The following commands assume Minikube with Docker. Run them from the repository root.

### 1. Start Kubernetes

```bash
minikube start --driver=docker --cpus=4 --memory=8192
kubectl cluster-info
```

### 2. Install the Kubernetes Gateway API CRDs

Install the Gateway API standard channel using the version supported by your cluster:

```bash
kubectl apply -f https://github.com/kubernetes-sigs/gateway-api/releases/latest/download/standard-install.yaml
kubectl get crd gateways.gateway.networking.k8s.io httproutes.gateway.networking.k8s.io
```

### 3. Install Argo CD

```bash
kubectl create namespace argocd
kubectl apply -n argocd \
  -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

kubectl rollout status deployment/argocd-server -n argocd
kubectl port-forward svc/argocd-server -n argocd 8080:443
```

Open `https://localhost:8080`. Retrieve the initial admin password:

```bash
kubectl -n argocd get secret argocd-initial-admin-secret \
  -o jsonpath="{.data.password}" | base64 --decode
```

The password should be changed after the initial login.

### 4. Install Argo Rollouts and the Gateway API plugin

```bash
helm repo add argo https://argoproj.github.io/argo-helm
helm repo update

kubectl create namespace argo-rollouts
helm upgrade --install argo-rollouts argo/argo-rollouts \
  --namespace argo-rollouts \
  --values gitops/infrastructure/gateway/values-rollouts.yaml

kubectl rollout status deployment/argo-rollouts \
  -n argo-rollouts
```

For a CLI view of Rollouts:

```bash
kubectl argo rollouts status vote -n vote
kubectl argo rollouts get rollout vote -n vote --watch
```

### 5. Install Traefik

```bash
helm repo add traefik https://traefik.github.io/charts
helm repo update

helm upgrade --install traefik traefik/traefik \
  --namespace traefik \
  --create-namespace \
  --values gitops/infrastructure/traefik/value-traefik.yaml

kubectl rollout status deployment/traefik -n traefik
```

Add local hostnames to the operating system host file if `vote.localhost` or `result.localhost` does not resolve to the cluster. On Minikube with Docker, use the cluster IP or configure an HTTP tunnel:

```bash
minikube tunnel
```

### 6. Install Prometheus

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

helm upgrade --install prometheus prometheus-community/prometheus \
  --namespace monitoring \
  --create-namespace

kubectl rollout status deployment/prometheus-server -n monitoring
kubectl port-forward svc/prometheus-server -n monitoring 9090:80
```

Prometheus is available at `http://localhost:9090`.

### 7. Create the PostgreSQL credential secret

Do not commit database passwords. Create the secret locally:

PowerShell:

```powershell
$DB_PASSWORD = Read-Host "Database password"
kubectl create namespace vote
kubectl create secret generic db-credentials `
  --namespace vote `
  --from-literal="POSTGRES_PASSWORD=$DB_PASSWORD"
$DB_PASSWORD = $null
```

Bash:

```bash
kubectl create namespace vote
read -s -p "Database password: " DB_PASSWORD
echo
kubectl create secret generic db-credentials \
  --namespace vote \
  --from-literal="POSTGRES_PASSWORD=$DB_PASSWORD"
unset DB_PASSWORD
```

### 8. Build and publish application images

Set your registry username and image tag once:

```bash
export DOCKER_USER=YOUR_DOCKERHUB_USERNAME
export IMAGE_TAG=v1.0.0

docker build -t "$DOCKER_USER/voting-app:$IMAGE_TAG" application/vote
docker build -t "$DOCKER_USER/worker-app:$IMAGE_TAG" application/worker
docker build -t "$DOCKER_USER/result-app:$IMAGE_TAG" application/result

docker login
docker push "$DOCKER_USER/voting-app:$IMAGE_TAG"
docker push "$DOCKER_USER/worker-app:$IMAGE_TAG"
docker push "$DOCKER_USER/result-app:$IMAGE_TAG"
```

Update `gitops/helm/*/values.yaml` with the registry and image tags used in the cluster, then commit and push the values.

### 9. Deploy the platform from Git

The root Application points Argo CD to `gitops/argocd/applications`. Applying it creates the database, Redis, vote, worker, and result child Applications.

```bash
kubectl apply -f gitops/argocd/root-application.yaml
```

Check synchronization:

```bash
kubectl get applications -n argocd
kubectl get rollout,service,httproute,pod -n vote
```

## Generate test traffic

Keep this running during a rollout:

```bash
./scripts/generate-vote-traffic.sh http://vote.localhost/
```

Optional tuning:

```bash
VOTE_URL=http://vote.localhost/ \
VOTE_INTERVAL=0.2 \
./scripts/generate-vote-traffic.sh
```

The script alternates vote choices, maintains a cookie jar, reports success and HTTP error counts, and stops cleanly with `Ctrl+C`.

## Observe and validate a rollout

### Verify application endpoints

```bash
curl -I http://vote.localhost/
curl http://vote.localhost/metrics
```

The metrics endpoint should expose `http_request_duration_seconds`.

### Observe the rollout

```bash
kubectl argo rollouts get rollout vote -n vote --watch
kubectl get rollout vote -n vote -o wide
kubectl get analysisrun -n vote
kubectl get httproute vote-route -n vote -o yaml
```

The Rollout should advance only while the AnalysisTemplate's success condition is satisfied.

### Trigger a rollout

Update the vote image tag in `gitops/helm/vote/values.yaml`, commit the change, and push it:

```bash
git add gitops/helm/vote/values.yaml
git commit -m "Promote vote application image"
git push
```

Argo CD reconciles the value change and Argo Rollouts starts the canary steps.

### Test rollback behavior

A failed rollout can be reproduced by increasing 5xx responses in the canary or changing the success condition in a controlled test environment. Then verify:

```bash
kubectl argo rollouts get rollout vote -n vote --watch
kubectl describe analysisrun -n vote
kubectl get pods -n vote
```

Expected behavior is an aborted rollout and traffic remaining or returning to the stable service.

## Operational commands

```bash
# Argo CD applications
kubectl get applications -n argocd
kubectl describe application vote -n argocd

# Rollout status
kubectl argo rollouts get rollout vote -n vote

# Manual promotion
kubectl argo rollouts promote vote -n vote

# Abort a rollout
kubectl argo rollouts abort vote -n vote

# Restart rollout promotion after a change
kubectl argo rollouts retry rollout vote -n vote

# Workload logs
kubectl logs -n vote -l app=vote --tail=100

# Platform resources
kubectl get all,httproute,rollout,analysisrun -n vote
```

## Troubleshooting

| Symptom | Likely area | Checks |
|---|---|---|
| Application is not reachable | Traefik or HTTPRoute | Confirm Traefik is ready, the Gateway exists, and `vote-route` references `traefik-gateway` |
| Argo CD shows no new release | Git or repository access | Verify the repository URL, revision, child Application paths, and Argo CD sync status |
| Canary does not change traffic | Rollout plugin or Gateway API | Confirm the plugin init container loaded and Rollout traffic routing uses the Gateway API plugin |
| Analysis remains inconclusive | Prometheus or metric | Open Prometheus and execute the success-rate query; verify the metric includes request observations |
| PostgreSQL pod cannot start | Secret or storage | Confirm `db-credentials` exists in `vote` and the storage class is available |
| Rollout remains paused | Analysis or pause step | Inspect AnalysisRuns and wait for the configured pause duration |
| 404 or 503 response | Service or selector | Confirm service selectors match pod labels and stable/canary pods are ready |

Useful diagnostic commands:

```bash
kubectl get events -n vote --sort-by=.metadata.creationTimestamp
kubectl describe rollout vote -n vote
kubectl describe analysisrun -n vote
kubectl describe httproute vote-route -n vote
kubectl get endpointslices -n vote
```

## Reliability and security considerations

- Database passwords are supplied through Kubernetes Secrets and must not be committed.
- Container tags should be immutable or tied to an image digest for repeatable deployments.
- Argo CD automated sync is currently not enabled in the root Application; promote only after reviewing changes or enable self-healing explicitly.
- Resource limits and requests should be added before production use.
- Network policies should restrict traffic between namespaces and workloads.
- TLS should terminate at a gateway or ingress before internet exposure.
- An Argo CD RBAC policy and least-privilege service accounts should be established for team environments.
- Rollout thresholds should be adjusted based on real service-level objectives and traffic volume.
- The local setup is a demonstration platform, not a production-hardened cluster.

![](./images/vote-app.png)

![](./images/argocd-1.png)
![](./images/argocd-2.png)

![](./images/traefik-1.png)
![](./images/traefik-2.png)


## Project summary

This project demonstrates practical DevOps and platform-engineering capabilities across the delivery lifecycle:

- Designed and deployed microservices on Kubernetes.
- Packaged application configuration using Helm.
- Implemented GitOps reconciliation with Argo CD.
- Automated progressive delivery with Argo Rollouts canary steps.
- Connected Gateway API routing to rollout traffic weights.
- Instrumented a Flask service with Prometheus metrics.
- Built metrics-based promotion and abort analysis.
- Managed Redis, PostgreSQL, Traefik, Prometheus, and application workloads.
- Automated repeated test traffic for rollout validation.
- Documented infrastructure setup, release flow, observability, troubleshooting, and rollback.
