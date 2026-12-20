#!/usr/bin/env bash
# Usage : ./metrics.sh [port]   (défaut 8081)
PORT="${1:-8081}"
B="http://localhost:${PORT}/actuator"

echo "== Métriques resilience4j disponibles (port $PORT) =="
curl -s "$B/metrics" | tr ',' '\n' | grep -i resilience || echo "(aucune : faire d'abord un emprunt pour créer les instances)"
echo
echo "== Retry : appels (tag name:pricing) =="
curl -s "$B/metrics/resilience4j.retry.calls?tag=name:pricing"
echo; echo
echo "== CircuitBreaker : appels (tag name:pricing) =="
curl -s "$B/metrics/resilience4j.circuitbreaker.calls?tag=name:pricing"
echo; echo
echo "== CircuitBreaker : état courant =="
curl -s "$B/circuitbreakers"
echo
