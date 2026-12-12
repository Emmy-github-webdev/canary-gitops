# canary-gitops

Prerequsite
- Docker
- Kubernetes
- Helm
- Argo CD
- Argo Rollouts
- Traefik
- Gateway API
- Prometheus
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