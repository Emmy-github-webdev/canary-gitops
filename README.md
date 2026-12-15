# canary-gitops
A developer pushes a new application version.

Argo CD deploys the updated manifests.

Argo Rollouts starts the canary deployment.

Traefik and Gateway API distribute traffic between stable and canary versions.

Prometheus monitors application performance.

An AnalysisTemplate evaluates the error rate.

If the error rate exceeds your threshold, Argo Rollouts aborts the rollout.

Traffic returns to the stable version.
## Prerequsite
- Docker
- Kubernetes
- Minikube
- Helm
- Argo CD
- Argo Rollouts
- Traefik
- Gateway API
- Prometheus
## Architecture
```
                  Git Repository
                        |
                        v
                     Argo CD
                        |
                        v
                  Argo Rollouts
                        |
                 Canary Deployment
                        |
                 +------+------+
                 |             |
                 v             v
            Stable Pods    Canary Pods
                 |             |
                 v             v
           vote-service   vote-canary-service
                 |             |
                 +------+------+
                        |
                        v
                 Traefik Gateway
                        |
                        v
                    HTTPRoute
                        |
                        v
                 External Users


          Internal Application Consumers
                        |
                        v
                vote-public-service
                        |
                        v
                 Voting Application


                  Prometheus
                      |
                      v
               AnalysisTemplate
                      |
                Argo Rollouts
                      |
               +------+------+
               |             |
            Healthy       Unhealthy
               |             |
               v             v
           Continue        Abort
            Rollout        Rollout
```
## Setup
- Build Docker images and push to Docker Hun
```
# Build
docker build -t voting-app:v1.0.0 .
# Tag
docker tag voting-app:v1.0.0 emmanuelogah/voting-app:v1.0.0
# Login
Docker login

# Push the image
docker push emmanuelogah/voting-app:v1.0.0
```

If you are using minikube, you can create secret for db password
```
read -s -p "Database password: " DB_PASSWORD
echo

kubectl create secret generic db-credentials \
  --namespace vote \
  --from-literal=POSTGRES_PASSWORD="$DB_PASSWORD"

unset DB_PASSWORD
```