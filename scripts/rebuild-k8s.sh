#!/bin/bash
# rebuild-k8s.sh : reconstruit la partie Kubernetes de ShopOps apres "terraform apply"
set -e
REGION=us-east-1
CLUSTER=eks-shopops
cd "$(dirname "$0")/.."
export HELM_CACHE_HOME=/tmp/helm-cache
export PATH=$PATH:$HOME/bin
command -v helm >/dev/null || curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | USE_SUDO=false HELM_INSTALL_DIR=$HOME/bin bash

echo "1/7 Connexion au cluster"
aws eks update-kubeconfig --name $CLUSTER --region $REGION

echo "2/7 Attente de 2 noeuds Ready"
until [ "$(kubectl get nodes --no-headers 2>/dev/null | grep -c ' Ready')" -ge 2 ]; do
  echo "   ... noeuds pas encore prets"; sleep 15
done

echo "3/7 Droits des pods (hop limit = 2)"
bash scripts/fix-imds.sh > /dev/null
kubectl rollout restart deployment ebs-csi-controller -n kube-system || true

echo "4/7 Application retail"
kubectl create namespace retail --dry-run=client -o yaml | kubectl apply -f -
kubectl apply -n retail -f k8s/kubernetes.yaml
kubectl delete deployment carts-dynamodb -n retail --ignore-not-found
kubectl delete svc carts-dynamodb -n retail --ignore-not-found
kubectl patch deployment ui -n retail --patch-file k8s/ui-liveness-patch.yaml
kubectl patch svc ui -n retail -p '{"spec":{"type":"LoadBalancer"}}'
kubectl apply -f k8s/jenkins-rbac.yaml

echo "5/7 Metrics-server et autoscaling"
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
kubectl apply -f k8s/hpa-ui.yaml

echo "6/7 Surveillance : Prometheus et Grafana"
kubectl apply -f k8s/storageclass-gp3.yaml
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null 2>&1 || true
helm repo update >/dev/null
helm upgrade --install monitoring prometheus-community/kube-prometheus-stack -n monitoring -f k8s/monitoring-values.yaml
kubectl wait --for=condition=Established crd/prometheusrules.monitoring.coreos.com --timeout=120s
kubectl apply -f k8s/prometheus-rules.yaml

echo "7/7 Termine. Adresses des Load Balancers (peuvent mettre 2 minutes) :"
kubectl get svc -A | grep LoadBalancer || true
echo "Jenkins : voir  terraform output jenkins_url  dans le dossier terraform"
