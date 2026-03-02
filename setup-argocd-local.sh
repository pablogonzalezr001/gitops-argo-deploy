#!/bin/bash
set -e
cd "$(dirname "$0")"

echo "=========================================="
echo "    🚀 Iniciando Setup de Argo CD         "
echo "=========================================="

echo "[1/5] Verificando Minikube..."
if ! minikube status | grep -q "Running"; then
    echo "Iniciando Minikube..."
    minikube start
else
    echo "Minikube ya está corriendo."
fi

echo "[2/5] Instalando Argo CD..."
kubectl create namespace argocd || true
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml --server-side --force-conflicts

echo "[3/5] Esperando a que los pods de Argo CD estén listos..."
kubectl wait --for=condition=ready pod --all -n argocd --timeout=300s

echo "[4/5] Instalando Argo CD Image Updater..."
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj-labs/argocd-image-updater/stable/config/install.yaml

echo "[5/5] Aplicando la Argo CD Application..."
# Aplicamos la aplicación que define la sincronización de GitOps con este repo.
# NOTA: Asegúrate de hacer push de los archivos yaml a GitHub antes de que Argo CD lo sincronice.
kubectl apply -f argo-application.yaml

echo "=========================================="
echo " ✅ Setup completado.                     "
echo " Para acceder a la UI de Argo CD ejecuta: "
echo " kubectl port-forward svc/argocd-server -n argocd 8080:443"
echo " La contraseña por defecto de admin es:"
echo " kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath=\"{.data.password}\" | base64 -d; echo"
echo "=========================================="
