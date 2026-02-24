#!/bin/bash
################################################################################
# Kubernetes Troubleshooting Helper Functions
# Native Agent Approach
#
# These functions are sourced by Claude agents to gather K8s diagnostic data
################################################################################

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

################################################################################
# POD FUNCTIONS
################################################################################

# k8s_pod_info <namespace> <pod-name>
# Get detailed pod information
k8s_pod_info() {
    local namespace="$1"
    local pod="$2"
    
    echo -e "${BLUE}=== Pod Information ===${NC}"
    kubectl get pod "$pod" -n "$namespace" -o wide
    echo
    
    echo -e "${BLUE}=== Pod Status Details ===${NC}"
    kubectl get pod "$pod" -n "$namespace" -o jsonpath='{range .status.containerStatuses[*]}{.name}{"\t"}{.state}{"\t"}Restarts: {.restartCount}{"\n"}{end}'
    echo
}

# k8s_pod_logs <namespace> <pod-name> [container-name]
# Get pod logs (last 100 lines)
k8s_pod_logs() {
    local namespace="$1"
    local pod="$2"
    local container="${3:-}"
    
    echo -e "${BLUE}=== Pod Logs (last 100 lines) ===${NC}"
    
    if [ -n "$container" ]; then
        kubectl logs "$pod" -n "$namespace" -c "$container" --tail=100
    else
        kubectl logs "$pod" -n "$namespace" --tail=100
    fi
}

# k8s_previous_logs <namespace> <pod-name> [container-name]
# Get logs from previous container instance (if crashed)
k8s_previous_logs() {
    local namespace="$1"
    local pod="$2"
    local container="${3:-}"
    
    echo -e "${BLUE}=== Previous Container Logs ===${NC}"
    
    if [ -n "$container" ]; then
        kubectl logs "$pod" -n "$namespace" -c "$container" --previous --tail=100 2>/dev/null || echo "No previous logs available"
    else
        kubectl logs "$pod" -n "$namespace" --previous --tail=100 2>/dev/null || echo "No previous logs available"
    fi
}

# k8s_describe_pod <namespace> <pod-name>
# Full kubectl describe output
k8s_describe_pod() {
    local namespace="$1"
    local pod="$2"
    
    echo -e "${BLUE}=== Pod Description ===${NC}"
    kubectl describe pod "$pod" -n "$namespace"
}

# k8s_list_pods <namespace>
# List all pods in namespace with status
k8s_list_pods() {
    local namespace="$1"
    
    echo -e "${BLUE}=== Pods in namespace: $namespace ===${NC}"
    kubectl get pods -n "$namespace" -o wide
}

################################################################################
# SERVICE & NETWORKING FUNCTIONS
################################################################################

# k8s_service_info <namespace> <service-name>
# Get service details
k8s_service_info() {
    local namespace="$1"
    local service="$2"
    
    echo -e "${BLUE}=== Service Information ===${NC}"
    kubectl get svc "$service" -n "$namespace" -o wide
    echo
    
    echo -e "${BLUE}=== Service Details ===${NC}"
    kubectl get svc "$service" -n "$namespace" -o yaml | grep -A10 "spec:"
    echo
}

# k8s_service_endpoints <namespace> <service-name>
# Check service endpoints
k8s_service_endpoints() {
    local namespace="$1"
    local service="$2"
    
    echo -e "${BLUE}=== Service Endpoints ===${NC}"
    kubectl get endpoints "$service" -n "$namespace"
    echo
    
    local ep_count=$(kubectl get endpoints "$service" -n "$namespace" -o jsonpath='{.subsets[*].addresses[*].ip}' | wc -w | tr -d ' ')
    
    if [ "$ep_count" -eq 0 ]; then
        echo -e "${RED}⚠️  No endpoints found! Service not reaching any pods.${NC}"
        echo
        echo -e "${YELLOW}Checking service selector vs pod labels:${NC}"
        kubectl get svc "$service" -n "$namespace" -o jsonpath='{.spec.selector}'
        echo
    else
        echo -e "${GREEN}✓ Found $ep_count endpoint(s)${NC}"
    fi
}

# k8s_list_services <namespace>
# List all services in namespace
k8s_list_services() {
    local namespace="$1"
    
    echo -e "${BLUE}=== Services in namespace: $namespace ===${NC}"
    kubectl get svc -n "$namespace"
}

# k8s_check_dns
# Check CoreDNS health
k8s_check_dns() {
    echo -e "${BLUE}=== CoreDNS Status ===${NC}"
    kubectl get pods -n kube-system -l k8s-app=kube-dns -o wide
    echo
    
    echo -e "${BLUE}=== CoreDNS Logs (recent) ===${NC}"
    kubectl logs -n kube-system -l k8s-app=kube-dns --tail=20 --prefix=true | head -50
}

################################################################################
# DEPLOYMENT FUNCTIONS
################################################################################

# k8s_deployment_status <namespace> <deployment-name>
# Get deployment status and replica counts
k8s_deployment_status() {
    local namespace="$1"
    local deployment="$2"
    
    echo -e "${BLUE}=== Deployment Status ===${NC}"
    kubectl get deployment "$deployment" -n "$namespace"
    echo
    
    echo -e "${BLUE}=== Deployment Details ===${NC}"
    kubectl get deployment "$deployment" -n "$namespace" -o jsonpath='{.status}' | jq '.'
    echo
    
    echo -e "${BLUE}=== ReplicaSets ===${NC}"
    kubectl get rs -n "$namespace" -l "$(kubectl get deployment "$deployment" -n "$namespace" -o jsonpath='{.spec.selector.matchLabels}' | jq -r 'to_entries | map("\(.key)=\(.value)") | join(",")')" 2>/dev/null || \
        kubectl get rs -n "$namespace" | grep "$deployment"
}

################################################################################
# RESOURCE FUNCTIONS
################################################################################

# k8s_node_resources
# Show node resource capacity and usage
k8s_node_resources() {
    echo -e "${BLUE}=== Node Resources ===${NC}"
    kubectl get nodes -o wide
    echo
    
    echo -e "${BLUE}=== Node Resource Allocation ===${NC}"
    kubectl top nodes 2>/dev/null || echo "metrics-server not available"
    echo
    
    echo -e "${BLUE}=== Node Conditions ===${NC}"
    kubectl get nodes -o custom-columns=NAME:.metadata.name,MEMORY-PRESSURE:.status.conditions[?\(@.type==\"MemoryPressure\"\)].status,DISK-PRESSURE:.status.conditions[?\(@.type==\"DiskPressure\"\)].status
}

# k8s_namespace_resources <namespace>
# Show resource usage for a namespace
k8s_namespace_resources() {
    local namespace="$1"
    
    echo -e "${BLUE}=== Resource Usage in $namespace ===${NC}"
    kubectl top pods -n "$namespace" 2>/dev/null || echo "metrics-server not available"
    echo
    
    echo -e "${BLUE}=== Pod Resource Requests/Limits ===${NC}"
    kubectl get pods -n "$namespace" -o custom-columns=NAME:.metadata.name,CPU-REQ:.spec.containers[*].resources.requests.cpu,MEM-REQ:.spec.containers[*].resources.requests.memory,CPU-LIM:.spec.containers[*].resources.limits.cpu,MEM-LIM:.spec.containers[*].resources.limits.memory
}

# k8s_get_quotas <namespace>
# Show resource quotas and limit ranges
k8s_get_quotas() {
    local namespace="$1"
    
    echo -e "${BLUE}=== Resource Quotas ===${NC}"
    kubectl get resourcequotas -n "$namespace" 2>/dev/null || echo "No resource quotas found"
    echo
    
    kubectl describe resourcequotas -n "$namespace" 2>/dev/null
    echo
    
    echo -e "${BLUE}=== Limit Ranges ===${NC}"
    kubectl get limitranges -n "$namespace" 2>/dev/null || echo "No limit ranges found"
}

# k8s_find_resource_issues <namespace>
# Find pods with resource-related problems
k8s_find_resource_issues() {
    local namespace="$1"
    
    echo -e "${BLUE}=== Pods with Resource Issues ===${NC}"
    
    echo -e "${YELLOW}OOMKilled pods:${NC}"
    kubectl get pods -n "$namespace" -o json | jq -r '.items[] | select(.status.containerStatuses[]?.lastState.terminated.reason == "OOMKilled") | .metadata.name' || echo "None"
    echo
    
    echo -e "${YELLOW}Pending pods (resource constraints):${NC}"
    kubectl get pods -n "$namespace" --field-selector=status.phase=Pending
}

################################################################################
# EVENT FUNCTIONS
################################################################################

# k8s_get_events <namespace> [resource-name]
# Get recent events for namespace or specific resource
k8s_get_events() {
    local namespace="$1"
    local resource="${2:-}"
    
    echo -e "${BLUE}=== Recent Events ===${NC}"
    
    if [ -n "$resource" ]; then
        kubectl get events -n "$namespace" --field-selector involvedObject.name="$resource" --sort-by='.lastTimestamp' | tail -20
    else
        kubectl get events -n "$namespace" --sort-by='.lastTimestamp' | tail -30
    fi
}

################################################################################
# UTILITY FUNCTIONS
################################################################################

# k8s_check_context
# Show current kubectl context
k8s_check_context() {
    echo -e "${BLUE}=== Current Context ===${NC}"
    kubectl config current-context
    echo
    kubectl cluster-info | head -1
}

# k8s_pod_exec <namespace> <pod> <command>
# Execute command in pod (for testing)
k8s_pod_exec() {
    local namespace="$1"
    local pod="$2"
    shift 2
    local command="$*"
    
    echo -e "${BLUE}=== Executing in pod: $pod ===${NC}"
    kubectl exec -n "$namespace" "$pod" -- $command
}

# k8s_quick_health <namespace>
# Quick health check of namespace
k8s_quick_health() {
    local namespace="$1"
    
    echo -e "${GREEN}=== Quick Health Check: $namespace ===${NC}"
    echo
    
    echo -e "${BLUE}Pods:${NC}"
    kubectl get pods -n "$namespace" --no-headers | wc -l | xargs echo "  Total:"
    kubectl get pods -n "$namespace" --field-selector=status.phase=Running --no-headers | wc -l | xargs echo "  Running:"
    kubectl get pods -n "$namespace" --field-selector=status.phase=Pending --no-headers | wc -l | xargs echo "  Pending:"
    kubectl get pods -n "$namespace" --field-selector=status.phase=Failed --no-headers | wc -l | xargs echo "  Failed:"
    echo
    
    echo -e "${BLUE}Recent Issues (last 10 events):${NC}"
    kubectl get events -n "$namespace" --sort-by='.lastTimestamp' | grep -i "warning\|error" | tail -10
}

################################################################################
# HELPER EXPORTS
################################################################################

# Make functions available when sourced
export -f k8s_pod_info
export -f k8s_pod_logs
export -f k8s_previous_logs
export -f k8s_describe_pod
export -f k8s_list_pods
export -f k8s_service_info
export -f k8s_service_endpoints
export -f k8s_list_services
export -f k8s_check_dns
export -f k8s_deployment_status
export -f k8s_node_resources
export -f k8s_namespace_resources
export -f k8s_get_quotas
export -f k8s_find_resource_issues
export -f k8s_get_events
export -f k8s_check_context
export -f k8s_pod_exec
export -f k8s_quick_health

echo -e "${GREEN}✓ Kubernetes helper functions loaded${NC}"
echo -e "${BLUE}Available functions:${NC}"
echo "  Pod: k8s_pod_info, k8s_pod_logs, k8s_previous_logs, k8s_describe_pod, k8s_list_pods"
echo "  Network: k8s_service_info, k8s_service_endpoints, k8s_list_services, k8s_check_dns"
echo "  Deployment: k8s_deployment_status"
echo "  Resources: k8s_node_resources, k8s_namespace_resources, k8s_get_quotas, k8s_find_resource_issues"
echo "  Events: k8s_get_events"
echo "  Utility: k8s_check_context, k8s_pod_exec, k8s_quick_health"
