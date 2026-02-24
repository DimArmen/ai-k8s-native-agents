# Function Reference

## Pod Functions

### k8s_pod_info
```bash
k8s_pod_info <namespace> <pod-name>
```
Get detailed pod information including status, containers, and restart counts.

**Example:**
```bash
k8s_pod_info production my-app-pod-xyz
```

### k8s_pod_logs
```bash
k8s_pod_logs <namespace> <pod-name> [container-name]
```
Get recent logs (last 100 lines) from a pod or specific container.

**Example:**
```bash
k8s_pod_logs production my-app-pod-xyz
k8s_pod_logs production my-app-pod-xyz app-container
```

### k8s_previous_logs
```bash
k8s_previous_logs <namespace> <pod-name> [container-name]
```
Get logs from previous container instance (useful when pod has crashed).

**Example:**
```bash
k8s_previous_logs production my-app-pod-xyz
```

### k8s_describe_pod
```bash
k8s_describe_pod <namespace> <pod-name>
```
Full `kubectl describe` output for detailed pod information.

### k8s_list_pods
```bash
k8s_list_pods <namespace>
```
List all pods in a namespace with their status.

## Service & Network Functions

### k8s_service_info
```bash
k8s_service_info <namespace> <service-name>
```
Get service configuration including type, ports, and selectors.

### k8s_service_endpoints
```bash
k8s_service_endpoints <namespace> <service-name>
```
Check service endpoints. Highlights if no endpoints are found (selector mismatch).

**Example:**
```bash
k8s_service_endpoints production backend-api
```

### k8s_list_services
```bash
k8s_list_services <namespace>
```
List all services in a namespace.

### k8s_check_dns
```bash
k8s_check_dns
```
Check CoreDNS pod health and recent logs.

## Deployment Functions

### k8s_deployment_status
```bash
k8s_deployment_status <namespace> <deployment-name>
```
Get deployment status, replica counts, and associated ReplicaSets.

**Example:**
```bash
k8s_deployment_status production my-app
```

## Resource Functions

### k8s_node_resources
```bash
k8s_node_resources
```
Show node capacity, resource usage, and conditions (memory/disk pressure).

### k8s_namespace_resources
```bash
k8s_namespace_resources <namespace>
```
Show resource usage for all pods in a namespace, plus requests/limits.

### k8s_get_quotas
```bash
k8s_get_quotas <namespace>
```
Display resource quotas and limit ranges for a namespace.

### k8s_find_resource_issues
```bash
k8s_find_resource_issues <namespace>
```
Find pods with resource-related problems (OOMKilled, Pending due to resources).

## Event Functions

### k8s_get_events
```bash
k8s_get_events <namespace> [resource-name]
```
Get recent events for a namespace or specific resource.

**Example:**
```bash
k8s_get_events production
k8s_get_events production my-app-pod
```

## Utility Functions

### k8s_check_context
```bash
k8s_check_context
```
Show current kubectl context and cluster info.

### k8s_pod_exec
```bash
k8s_pod_exec <namespace> <pod> <command>
```
Execute a command inside a pod (for connectivity testing).

**Example:**
```bash
k8s_pod_exec production debug-pod curl http://backend-api
```

### k8s_quick_health
```bash
k8s_quick_health <namespace>
```
Quick health overview: pod counts by phase, recent issues.

## Usage in Agents

Always source the functions first:

```bash
source "$(git rev-parse --show-toplevel)/.claude/tools/k8s/k8s-helpers.sh"

# Then use functions
k8s_pod_info production my-pod
k8s_service_endpoints production my-service
```

## Safety Note

All functions are **read-only**. They only execute:
- `kubectl get`
- `kubectl describe`
- `kubectl logs`
- `kubectl top`
- `kubectl exec` (for diagnostics only)

No write operations (`apply`, `delete`, `edit`, `patch`) are included.
