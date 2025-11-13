# k8s-boot

Kubernetes manifests for the SynergyChat application stack.

## Overview

This repository contains Kubernetes deployment configurations for a multi-component chat application:

- **Web Frontend**: User-facing web interface
- **API Backend**: REST API with persistent storage
- **Crawler**: Multi-instance web crawler service
- **Test Workloads**: CPU and memory test pods with autoscaling

## Prerequisites

- Kubernetes cluster (v1.19+)
- kubectl configured to access your cluster
- Nginx Ingress Controller installed
- Metrics Server (for HPA functionality)

## Local Development Setup

Add the following entries to `/etc/hosts`:

```
127.0.0.1        synchat.internal
127.0.0.1        synchatapi.internal
```

Test with: `ping synchat.internal`

## Architecture

```
┌──────────────┐     ┌──────────────┐
│   Ingress    │────▶│ Web Service  │
│ (nginx)      │     │   (Port 80)  │
└──────────────┘     └──────────────┘
                            │
                     ┌──────▼──────┐
                     │ Web Pods    │
                     │ (HPA 1-4)   │
                     └─────────────┘

┌──────────────┐     ┌──────────────┐
│   Ingress    │────▶│ API Service  │
│ (nginx)      │     │   (Port 80)  │
└──────────────┘     └──────────────┘
                            │
                     ┌──────▼──────┐
                     │  API Pod    │
                     │  (PVC)      │
                     └─────────────┘

┌──────────────────────────────┐
│  Crawler Namespace           │
│  ┌────────────────────────┐  │
│  │ Crawler Pod            │  │
│  │ - Container 1 (8080)   │  │
│  │ - Container 2 (8081)   │  │
│  │ - Container 3 (8082)   │  │
│  │ (Shared emptyDir)      │  │
│  └────────────────────────┘  │
└──────────────────────────────┘
```

## Deployment

### Quick Start

Deploy all resources:

```bash
make deploy
```

### Manual Deployment

1. **Create namespaces**:
   ```bash
   kubectl create namespace crawler --dry-run=client -o yaml | kubectl apply -f -
   ```

2. **Deploy in order**:
   ```bash
   # ConfigMaps first
   kubectl apply -f *-configmap.yaml

   # Storage
   kubectl apply -f api-pvc.yaml

   # Deployments
   kubectl apply -f *-deployment.yaml

   # Services
   kubectl apply -f *-service.yaml

   # Ingress
   kubectl apply -f app-ingress.yaml

   # Autoscalers
   kubectl apply -f *-hpa.yaml
   ```

3. **Verify deployment**:
   ```bash
   kubectl get all
   kubectl get all -n crawler
   ```

## Resource Configuration

All deployments include:

- **Resource Requests/Limits**: Ensures proper scheduling and prevents resource exhaustion
- **Health Probes**: Liveness and readiness checks for automatic recovery
- **Labels**: Consistent labeling (`app`, `component`, `version`) for organization
- **HPA v2**: Advanced autoscaling with CPU/memory metrics and behavior policies

### Resource Allocations

| Component | CPU Request | CPU Limit | Memory Request | Memory Limit |
|-----------|-------------|-----------|----------------|--------------|
| Web       | 100m        | 500m      | 128Mi          | 512Mi        |
| API       | 200m        | 1000m     | 256Mi          | 1Gi          |
| Crawler   | 100m/each   | 500m/each | 128Mi/each     | 512Mi/each   |
| TestCPU   | 5m          | 10m       | 32Mi           | 64Mi         |
| TestRAM   | 10m         | 100m      | 128Mi          | 256Mi        |

## Autoscaling

### Web HPA
- Min: 1, Max: 4 replicas
- CPU target: 50%
- Memory target: 70%
- Smart scaling policies for fast scale-up, gradual scale-down

### TestCPU HPA
- Min: 1, Max: 3 replicas
- CPU target: 50%
- Demonstrates CPU-based autoscaling behavior

## Monitoring

Check pod status:
```bash
kubectl get pods -o wide
kubectl get pods -n crawler -o wide
```

View HPA metrics:
```bash
kubectl get hpa
kubectl describe hpa web-hpa
```

Check resource usage:
```bash
kubectl top pods
kubectl top nodes
```

## Troubleshooting

### Pods not starting
```bash
kubectl describe pod <pod-name>
kubectl logs <pod-name>
```

### HPA not scaling
```bash
# Ensure metrics-server is running
kubectl get deployment metrics-server -n kube-system

# Check HPA status
kubectl describe hpa <hpa-name>
```

### Ingress not working
```bash
# Verify ingress controller
kubectl get pods -n ingress-nginx

# Check ingress resource
kubectl describe ingress app-ingress
```

## Cleanup

Remove all resources:
```bash
make clean
```

Or manually:
```bash
kubectl delete -f *-hpa.yaml
kubectl delete -f app-ingress.yaml
kubectl delete -f *-service.yaml
kubectl delete -f *-deployment.yaml
kubectl delete -f api-pvc.yaml
kubectl delete -f *-configmap.yaml
kubectl delete namespace crawler
```

## Contributing

When modifying manifests:
1. Never commit runtime status fields or kubectl annotations
2. Always specify resource requests and limits
3. Include health probes for all user-facing services
4. Use semantic versioning in labels
5. Test changes in a development cluster first

## License

See LICENSE file for details.
