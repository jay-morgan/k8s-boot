.PHONY: help deploy deploy-configmaps deploy-storage deploy-deployments deploy-services deploy-ingress deploy-hpa status logs clean validate namespace

# Default target
help:
	@echo "k8s-boot Makefile"
	@echo ""
	@echo "Available targets:"
	@echo "  make deploy              - Deploy all resources in correct order"
	@echo "  make deploy-configmaps   - Deploy only ConfigMaps"
	@echo "  make deploy-storage      - Deploy only PersistentVolumeClaims"
	@echo "  make deploy-deployments  - Deploy only Deployments"
	@echo "  make deploy-services     - Deploy only Services"
	@echo "  make deploy-ingress      - Deploy only Ingress"
	@echo "  make deploy-hpa          - Deploy only HorizontalPodAutoscalers"
	@echo "  make namespace           - Create required namespaces"
	@echo "  make status              - Show status of all resources"
	@echo "  make logs                - Show logs from all pods"
	@echo "  make validate            - Validate all YAML manifests"
	@echo "  make clean               - Delete all resources"

# Create namespaces
namespace:
	@echo "Creating namespaces..."
	@kubectl create namespace crawler --dry-run=client -o yaml | kubectl apply -f -

# Deploy all resources in correct order
deploy: namespace deploy-configmaps deploy-storage deploy-deployments deploy-services deploy-ingress deploy-hpa
	@echo ""
	@echo "✓ All resources deployed successfully!"
	@echo ""
	@echo "Check status with: make status"

# Deploy ConfigMaps
deploy-configmaps:
	@echo "Deploying ConfigMaps..."
	@kubectl apply -f api-configmap.yaml
	@kubectl apply -f web-configmap.yaml
	@kubectl apply -f crawler-configmap.yaml
	@kubectl apply -f testram-configmap.yaml

# Deploy storage
deploy-storage:
	@echo "Deploying PersistentVolumeClaims..."
	@kubectl apply -f api-pvc.yaml

# Deploy deployments
deploy-deployments:
	@echo "Deploying Deployments..."
	@kubectl apply -f api-deployment.yaml
	@kubectl apply -f web-deployment.yaml
	@kubectl apply -f crawler-deployment.yaml
	@kubectl apply -f testcpu-deployment.yaml
	@kubectl apply -f testram-deployment.yaml
	@echo "Waiting for deployments to be ready..."
	@kubectl wait --for=condition=available --timeout=300s deployment/synergychat-api || true
	@kubectl wait --for=condition=available --timeout=300s deployment/synergychat-web || true
	@kubectl wait --for=condition=available --timeout=300s deployment/synergychat-crawler -n crawler || true

# Deploy services
deploy-services:
	@echo "Deploying Services..."
	@kubectl apply -f api-service.yaml
	@kubectl apply -f web-service.yaml
	@kubectl apply -f crawler-service.yaml

# Deploy ingress
deploy-ingress:
	@echo "Deploying Ingress..."
	@kubectl apply -f app-ingress.yaml

# Deploy HPAs
deploy-hpa:
	@echo "Deploying HorizontalPodAutoscalers..."
	@kubectl apply -f web-hpa.yaml
	@kubectl apply -f testcpu-hpa.yaml

# Show status
status:
	@echo "=== Default Namespace ==="
	@kubectl get all
	@echo ""
	@echo "=== Crawler Namespace ==="
	@kubectl get all -n crawler
	@echo ""
	@echo "=== HorizontalPodAutoscalers ==="
	@kubectl get hpa
	@echo ""
	@echo "=== Ingress ==="
	@kubectl get ingress
	@echo ""
	@echo "=== PersistentVolumeClaims ==="
	@kubectl get pvc

# Show logs from all pods
logs:
	@echo "=== Web Logs ==="
	@kubectl logs -l app=synergychat-web --tail=50 --prefix=true || true
	@echo ""
	@echo "=== API Logs ==="
	@kubectl logs -l app=synergychat-api --tail=50 --prefix=true || true
	@echo ""
	@echo "=== Crawler Logs ==="
	@kubectl logs -l app=synergychat-crawler -n crawler --tail=50 --prefix=true || true

# Validate YAML files
validate:
	@echo "Validating YAML manifests..."
	@kubectl apply --dry-run=client -f api-configmap.yaml
	@kubectl apply --dry-run=client -f api-deployment.yaml
	@kubectl apply --dry-run=client -f api-pvc.yaml
	@kubectl apply --dry-run=client -f api-service.yaml
	@kubectl apply --dry-run=client -f app-ingress.yaml
	@kubectl apply --dry-run=client -f crawler-configmap.yaml
	@kubectl apply --dry-run=client -f crawler-deployment.yaml
	@kubectl apply --dry-run=client -f crawler-service.yaml
	@kubectl apply --dry-run=client -f testcpu-deployment.yaml
	@kubectl apply --dry-run=client -f testcpu-hpa.yaml
	@kubectl apply --dry-run=client -f testram-configmap.yaml
	@kubectl apply --dry-run=client -f testram-deployment.yaml
	@kubectl apply --dry-run=client -f web-configmap.yaml
	@kubectl apply --dry-run=client -f web-deployment.yaml
	@kubectl apply --dry-run=client -f web-hpa.yaml
	@kubectl apply --dry-run=client -f web-service.yaml
	@echo "✓ All manifests are valid!"

# Clean up all resources
clean:
	@echo "Deleting all resources..."
	@kubectl delete -f web-hpa.yaml --ignore-not-found=true
	@kubectl delete -f testcpu-hpa.yaml --ignore-not-found=true
	@kubectl delete -f app-ingress.yaml --ignore-not-found=true
	@kubectl delete -f web-service.yaml --ignore-not-found=true
	@kubectl delete -f api-service.yaml --ignore-not-found=true
	@kubectl delete -f crawler-service.yaml --ignore-not-found=true
	@kubectl delete -f web-deployment.yaml --ignore-not-found=true
	@kubectl delete -f api-deployment.yaml --ignore-not-found=true
	@kubectl delete -f crawler-deployment.yaml --ignore-not-found=true
	@kubectl delete -f testcpu-deployment.yaml --ignore-not-found=true
	@kubectl delete -f testram-deployment.yaml --ignore-not-found=true
	@kubectl delete -f api-pvc.yaml --ignore-not-found=true
	@kubectl delete -f api-configmap.yaml --ignore-not-found=true
	@kubectl delete -f web-configmap.yaml --ignore-not-found=true
	@kubectl delete -f crawler-configmap.yaml --ignore-not-found=true
	@kubectl delete -f testram-configmap.yaml --ignore-not-found=true
	@echo "Note: Namespace 'crawler' not deleted. Delete manually if needed with: kubectl delete namespace crawler"
	@echo "✓ Cleanup complete!"
