#!/usr/bin/env bash
# Quick end-to-end check from ops01 or the laptop. Usage: smoke-test.sh <app-ip> [admin-token]
set -u
APP=${1:?usage: smoke-test.sh <app-ip> [admin-token]}
TOKEN=${2:-}
ok=0; bad=0
check() { if eval "$2" >/dev/null 2>&1; then echo "PASS $1"; ok=$((ok+1)); else echo "FAIL $1"; bad=$((bad+1)); fi; }
check "health is ok"                 "curl -fsS http://$APP:8080/health | grep -q '\"status\":\"ok\"'"
check "products list"                "curl -fsS http://$APP:8080/products | grep -q 'Demo'"
check "create order -> 201"          "test \$(curl -s -o /dev/null -w '%{http_code}' -X POST -H 'Content-Type: application/json' -d '{\"email\":\"smoke@example.com\",\"product_id\":1,\"quantity\":1}' http://$APP:8080/api/orders) = 201"
check "orders without token -> 401"  "test \$(curl -s -o /dev/null -w '%{http_code}' http://$APP:8080/api/orders) = 401"
[ -n "$TOKEN" ] && check "orders with token -> 200" "test \$(curl -s -o /dev/null -w '%{http_code}' -H 'X-Admin-Token: $TOKEN' http://$APP:8080/api/orders) = 200"
check "metrics exposed"              "curl -fsS http://$APP:8080/metrics | grep -q shop_http_requests_total"
echo "passed=$ok failed=$bad"; [ "$bad" -eq 0 ]
