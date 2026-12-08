
#!/bin/bash

set -Eeuo pipefail

STATE_DIR="$HOME/.gitops-lab"
RESTART_JENKINS="${RESTART_JENKINS:-true}"

ARGOCD_NAMESPACE="argocd"
MONITORING_NAMESPACE="monitoring"

mkdir -p "$STATE_DIR"

echo "======================================"
echo "Restarting GitOps Lab Services"
echo "======================================"

# ------------------------------------------
# Check Docker and Minikube
# ------------------------------------------

if ! docker info >/dev/null 2>&1; then
    echo "Docker daemon is unavailable."
    echo "Start Docker Desktop and retry."
    exit 1
fi

if ! minikube status >/dev/null 2>&1; then
    echo "Minikube is not healthy or not running."
    echo "Run ./start-gitops.sh first."
    exit 1
fi

kubectl wait \
    --for=condition=Ready node \
    --all \
    --timeout=180s

# ------------------------------------------
# Stop existing port forwards
# ------------------------------------------

echo ""
echo "Stopping existing port forwards..."

for pidfile in "$STATE_DIR"/*.pid; do
    [[ -f "$pidfile" ]] || continue

    PID=$(cat "$pidfile")

    if kill -0 "$PID" 2>/dev/null; then
        kill "$PID" 2>/dev/null || true
        echo "Stopped port-forward PID $PID"
    fi

    rm -f "$pidfile"
done

# ------------------------------------------
# Restart Kubernetes deployments
# ------------------------------------------

restart_deployment() {
    local namespace="$1"
    local deployment="$2"

    if kubectl get deployment "$deployment" \
        -n "$namespace" >/dev/null 2>&1; then

        echo ""
        echo "Restarting $deployment in $namespace..."

        kubectl rollout restart deployment/"$deployment" \
            -n "$namespace"

        kubectl rollout status deployment/"$deployment" \
            -n "$namespace" \
            --timeout=180s
    else
        echo "$deployment not found in $namespace. Skipping."
    fi
}

echo ""
echo "Restarting Argo CD..."

restart_deployment argocd argocd-server
restart_deployment argocd argocd-repo-server
restart_deployment argocd argocd-applicationset-controller
restart_deployment argocd argocd-dex-server
restart_deployment argocd argocd-notifications-controller

echo ""
echo "Restarting Monitoring..."

restart_deployment monitoring grafana
restart_deployment monitoring prometheus-server

# ------------------------------------------
# Restart Jenkins container (optional)
# ------------------------------------------

if [[ "$RESTART_JENKINS" == "true" ]]; then
    echo ""
    echo "Restarting Jenkins..."

    if docker container inspect jenkins >/dev/null 2>&1; then
        docker restart jenkins
        echo "Jenkins restarted."
    else
        echo "Jenkins container not found. Skipping."
    fi
fi

# ------------------------------------------
# Start port forwards
# ------------------------------------------

start_port_forward() {
    local name="$1"
    local namespace="$2"
    local service="$3"
    local local_port="$4"
    local remote_port="$5"

    local pidfile="$STATE_DIR/$name.pid"
    local logfile="$STATE_DIR/$name.log"

    if [[ -f "$pidfile" ]]; then
        local old_pid
        old_pid=$(cat "$pidfile")

        if kill -0 "$old_pid" 2>/dev/null; then
            kill "$old_pid" 2>/dev/null || true
        fi

        rm -f "$pidfile"
    fi

    if ! kubectl get svc "$service" \
        -n "$namespace" >/dev/null 2>&1; then
        echo "$service not found. Skipping $name."
        return 0
    fi

    if lsof -nP -iTCP:"$local_port" -sTCP:LISTEN \
        >/dev/null 2>&1; then
        echo "Port $local_port is occupied. Skipping $name."
        return 0
    fi

    echo "Starting $name port-forward..."

    nohup kubectl port-forward \
        -n "$namespace" \
        "svc/$service" \
        "$local_port:$remote_port" \
        --address 127.0.0.1 \
        > "$logfile" 2>&1 < /dev/null &

    local pid=$!
    echo "$pid" > "$pidfile"

    sleep 2

    if kill -0 "$pid" 2>/dev/null; then
        echo "$name port-forward started."
    else
        echo "$name port-forward failed. Check $logfile"
        rm -f "$pidfile"
    fi
}

echo ""
echo "Starting UI port forwards..."

start_port_forward argocd argocd argocd-server 8080 443
start_port_forward grafana monitoring grafana 3000 80
start_port_forward prometheus monitoring prometheus-server 9090 80

# ------------------------------------------
# Final status
# ------------------------------------------

echo ""
echo "======================================"
echo "GitOps Services Restart Completed"
echo "======================================"

echo ""
echo "Argo CD:"
kubectl get pods -n argocd

echo ""
echo "Monitoring:"
kubectl get pods -n monitoring

echo ""
echo "Access URLs:"
echo "Argo CD:    https://localhost:8080"
echo "Grafana:    http://localhost:3000"
echo "Prometheus: http://localhost:9090"
echo "Jenkins:    http://localhost:8081"

echo ""
echo "Logs: $STATE_DIR/"
