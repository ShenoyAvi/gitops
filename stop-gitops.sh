
#!/bin/bash

set -euo pipefail

STATE_DIR="$HOME/.gitops-lab"
STOP_JENKINS="${STOP_JENKINS:-true}"

echo "=================================="
echo "Stopping GitOps Lab Environment"
echo "=================================="

# Stop port-forward processes started by the start script
if [ -d "$STATE_DIR" ]; then
    for pidfile in "$STATE_DIR"/*.pid; do
        [ -f "$pidfile" ] || continue

        PID=$(cat "$pidfile")

        if kill -0 "$PID" 2>/dev/null; then
            echo "Stopping port-forward PID $PID"
            kill "$PID" 2>/dev/null || true
        fi

        rm -f "$pidfile"
    done
fi

# Stop Jenkins separately (it runs outside Minikube)
if [ "$STOP_JENKINS" = "true" ]; then
    if docker ps --format '{{.Names}}' | grep -qx jenkins; then
        echo "Stopping Jenkins..."
        docker stop jenkins
    else
        echo "Jenkins is already stopped."
    fi
fi

# Stop Minikube. This stops Kubernetes and all its workloads,
# including Argo CD, Prometheus and Grafana.
if minikube status >/dev/null 2>&1; then
    echo "Stopping Minikube..."
    minikube stop
else
    echo "Minikube is already stopped or unavailable."
fi

echo ""
echo "=================================="
echo "GitOps Lab Environment Stopped"
echo "=================================="
