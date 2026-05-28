#!/bin/bash

set -uo pipefail

NS="devops-portfolio"
ERRORS=0

ok()   { echo "  [OK]   $1"; }
fail() { echo "  [FAIL] $1"; ERRORS=$((ERRORS+1)); }

echo "=== Verificación Helm + Ingress — TP ==="
echo ""

echo "--- Helm release ---"
if helm status mi-app -n "$NS" &>/dev/null; then
    STATUS=$(helm status mi-app -n "$NS" | grep STATUS | awk '{print $2}')
    ok "Release mi-app → $STATUS"
else
    fail "Release mi-app no encontrado"
fi

echo ""
echo "--- Pods ---"
while read -r line; do
    NAME=$(echo "$line" | awk '{print $1}')
    READY=$(echo "$line" | awk '{print $2}')
    STATUS=$(echo "$line" | awk '{print $3}')

    if [ "$STATUS" = "Running" ]; then
        ok "$NAME → $STATUS ($READY)"
    else
        fail "$NAME → $STATUS"
    fi
done < <(kubectl get pods -n "$NS" --no-headers)

echo ""
echo "--- Ingress ---"
while read -r line; do
    NAME=$(echo "$line" | awk '{print $1}')
    HOST=$(echo "$line" | awk '{print $3}')
    ok "$NAME → host: $HOST"
done < <(kubectl get ingress -n "$NS" --no-headers)

echo ""
echo "--- Healthcheck via Ingress ---"

NODE_IP=$(kubectl get nodes -o jsonpath='{.items[0].status.addresses[0].address}')

for path in "/" "/health" "/api/notes"; do
    CODE=$(curl -s -o /dev/null -w "%{http_code}" \
        -H "Host: devops-portfolio.dev" \
        http://$NODE_IP:30080$path)

    if [ "$CODE" -eq 200 ]; then
        ok "$path → HTTP $CODE"
    else
        fail "$path → HTTP $CODE"
    fi
done

echo ""

if [ "$ERRORS" -eq 0 ]; then
    echo "TP OK ✔"
else
    echo "$ERRORS checks fallaron ❌"
fi
