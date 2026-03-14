#!/bin/bash
# =============================================================================
# user-data.sh — Bootstrap script for the API Monitor EC2 instance
# Runs as root on first boot via EC2 user data
# =============================================================================

set -euo pipefail
exec > /var/log/user-data.log 2>&1

echo ">>> [1/7] Updating system packages..."
apt-get update -y
apt-get upgrade -y

echo ">>> [2/7] Installing Python 3, pip, and system dependencies..."
apt-get install -y python3 python3-pip python3-venv git curl

echo ">>> [3/7] Creating app directory and virtual environment..."
mkdir -p /opt/api-monitor
cd /opt/api-monitor

python3 -m venv venv
source venv/bin/activate

echo ">>> [4/7] Installing Python packages..."
pip install --upgrade pip
pip install fastapi uvicorn strawberry-graphql httpx

echo ">>> [5/7] Writing the FastAPI application..."
cat > /opt/api-monitor/main.py << 'PYEOF'
import httpx
import strawberry
from fastapi import FastAPI
from strawberry.fastapi import GraphQLRouter

app = FastAPI(title="API Monitor", version="1.0.0")

# ── REST: root health check ──────────────────────────────────────────────────
@app.get("/")
def root():
    return {
        "status": "ok",
        "message": "API Monitor is running",
        "endpoints": {
            "health":   "/",
            "check":    "/check",
            "graphql":  "/graphql"
        }
    }

# ── REST: external API status check ─────────────────────────────────────────
@app.get("/check")
def check_external_api():
    target = "https://httpbin.org/get"
    try:
        response = httpx.get(target, timeout=5)
        return {
            "target_url":   target,
            "status_code":  response.status_code,
            "reachable":    True
        }
    except httpx.RequestError as exc:
        return {
            "target_url":   target,
            "status_code":  None,
            "reachable":    False,
            "error":        str(exc)
        }

# ── GraphQL schema ───────────────────────────────────────────────────────────
@strawberry.type
class ApiStatus:
    target_url:  str
    status_code: int
    reachable:   bool

@strawberry.type
class Query:
    @strawberry.field
    def health(self) -> str:
        return "API Monitor is healthy"

    @strawberry.field
    def check_api(self) -> ApiStatus:
        target = "https://httpbin.org/get"
        try:
            response = httpx.get(target, timeout=5)
            return ApiStatus(
                target_url=target,
                status_code=response.status_code,
                reachable=True
            )
        except httpx.RequestError:
            return ApiStatus(
                target_url=target,
                status_code=0,
                reachable=False
            )

schema = strawberry.Schema(query=Query)
graphql_app = GraphQLRouter(schema)
app.include_router(graphql_app, prefix="/graphql")
PYEOF

echo ">>> [6/7] Creating systemd service..."
cat > /etc/systemd/system/api-monitor.service << 'SVCEOF'
[Unit]
Description=API Monitor FastAPI Service
After=network.target

[Service]
User=root
WorkingDirectory=/opt/api-monitor
ExecStart=/opt/api-monitor/venv/bin/uvicorn main:app --host 0.0.0.0 --port 80
Restart=always
RestartSec=5
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
SVCEOF

echo ">>> [7/7] Enabling and starting the service..."
systemctl daemon-reload
systemctl enable api-monitor
systemctl start api-monitor

echo ">>> Bootstrap complete. API Monitor is live on port 80."
