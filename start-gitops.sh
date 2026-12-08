
#!/bin/bash

set -Eeuo pipefail

# ------------------------------------------
# Configuration
# ------------------------------------------

STATE_DIR="$HOME/.gitops-lab"

MINIKUBE_DRIVER="docker"

ARGOCD_NAMESPACE="argocd"
MONITORING_NAMESPACE="monitoring"

ARGOCD_PORT="8080"
GRAFANA_PORT="3000"
PROMETHEUS_PORT="9090"
JENKINS_PORT="8081"

mkdir -p "$STATE_DIR"

# ------------------------------------------
# Helper functions
# ------------------------------------------

start_port_forward() {
    local name="$1"
    local namespace="$2"
    local service="$3"
    local local_port="$4"
    local remote_port="$5"

    local pidfile="$STATE_DIR/$name.pid"
    local logfile="$STATE_DIR/$name.log"

    echo ""
    echo "Starting $name port-forward..."

    # Check if our previously started process is alive
    if [[ -f "$pidfile" ]]; then
        local old_pid
        old_pid=$(cat "$pidfile")

        if kill -0 "$old_pid" 2>/dev/null; then
            echo "$name port-forward is already running (PID: $old_pid)."
            return 0
        fi

        rm -f "$pidfile"
    fi

    # Check whether the Kubernetes service exists
    if ! kubectl get svc "$service" \
        -n "$namespace" >/dev/null 2>&1; then
        echo "Service $service not found in namespace $namespace."
        echo "Skipping $name."
        return 0
    fi

    # Check whether the local port is already occupied
    if lsof -nP -iTCP:"$local_port" -sTCP:LISTEN \
        >/dev/null 2>&1; then
        echo "Port $local_port is already occupied."
        echo "Skipping $name to avoid a port conflict."
        return 0
    fi

    # Start port-forward in the background
    nohup kubectl port-forward \
        -n "$namespace" \
        "svc/$service" \
        "$local_port:$remote_port" \
        --address 127.0.0.1 \
        > "$logfile" 2>&1 < /dev/null &

    local pid=$!
    echo "$pid" > "$pidfile"

    # Verify that the process remains alive
    sleep 2

    if kill -0 "$pid" 2>/dev/null; then
        echo "$name port-forward started (PID: $pid)."
    else
        echo "$name port-forward failed."
        echo "Check logs: $logfile"
        rm -f "$pidfile"
    fi
}

# ------------------------------------------
# Start Docker
# ------------------------------------------

echo "======================================"
echo "Starting GitOps Lab Environment"
echo "======================================"

if ! docker info >/dev/null 2>&1; then
    echo ""
    echo "Docker Desktop is not running."
    echo "Please start Docker Desktop and rerun this script."
    exit 1
fi

echo "Docker is running."

# ------------------------------------------
# Start Minikube / Kubernetes
# ------------------------------------------

echo ""
echo "Starting Minikube..."

minikube start --driver="$MINIKUBE_DRIVER"

echo ""
echo "Waiting for Kubernetes node..."

kubectl wait \
    --for=condition=Ready node \
    --all \
    --timeout=180s

echo "Kubernetes node is ready."

# ------------------------------------------
# Start Jenkins
# ------------------------------------------

echo ""
echo "Checking Jenkins..."

if docker container inspect jenkins >/dev/null 2>&1; then
    if [[ "$(docker inspect -f '{{.State.Running}}' jenkins)" != "true" ]]; then
        echo "Starting Jenkins container..."
        docker start jenkins
    else
        echo "Jenkins is already running."
    fi
else
    echo "Jenkins container not found. Skipping."
fi

# ------------------------------------------
# Wait for Kubernetes workloads
# ------------------------------------------

echo ""
echo "Waiting for Argo CD server..."

if kubectl get deployment argocd-server \
    -n "$ARGOCD_NAMESPACE" >/dev/null 2>&1; then

    kubectl rollout status deployment/argocd-server \
        -n "$ARGOCD_NAMESPACE" \
        --timeout=180s
else
    echo "Argo CD deployment not found."
fi

echo ""
echo "Waiting for Grafana..."

if kubectl get deployment grafana \
    -n "$MONITORING_NAMESPACE" >/dev/null 2>&1; then

    kubectl rollout status deployment/grafana \
        -n "$MONITORING_NAMESPACE" \
        --timeout=180s
else
    echo "Grafana deployment not found."
fi

echo ""
echo "Waiting for Prometheus..."

if kubectl get deployment prometheus-server \
    -n "$MONITORING_NAMESPACE" >/dev/null 2>&1; then

    kubectl rollout status deployment/prometheus-server \
        -n "$MONITORING_NAMESPACE" \
        --timeout=180s
else
    echo "Prometheus deployment not found."
fi

# ------------------------------------------
# Start UI port forwards
# ------------------------------------------

start_port_forward \
    "argocd" \
    "$ARGOCD_NAMESPACE" \
    "argocd-server" \
    "$ARGOCD_PORT" \
    "443"

start_port_forward \
    "grafana" \
    "$MONITORING_NAMESPACE" \
    "grafana" \
    "$GRAFANA_PORT" \
    "80"

start_port_forward \
    "prometheus" \
    "$MONITORING_NAMESPACE" \
    "prometheus-server" \
    "$PROMETHEUS_PORT" \
    "80"

# ------------------------------------------
# Summary
# ------------------------------------------

echo ""
echo "======================================"
echo "GitOps Lab Environment Started"
echo "======================================"

echo ""
echo "UI Access:"

echo "Argo CD:    https://localhost:$ARGOCD_PORT"
echo "Grafana:    http://localhost:$GRAFANA_PORT"
echo "Prometheus: http://localhost:$PROMETHEUS_PORT"
echo "Jenkins:    http://localhost:$JENKINS_PORT"

echo ""
echo "Kubernetes Nodes:"
kubectl get nodes

echo ""
echo "Argo CD Pods:"
kubectl get pods -n "$ARGOCD_NAMESPACE"

echo ""
echo "Monitoring Pods:"
kubectl get pods -n "$MONITORING_NAMESPACE"

echo ""
echo "Port-forward logs:"
echo "$STATE_DIR/"

echo ""
echo "To stop the environment:"
echo "./stop-gitops.sh"

echo ""
echo "Done!"
