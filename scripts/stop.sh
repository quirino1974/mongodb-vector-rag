#!/usr/bin/env bash
# Arresto del laboratorio. Dati e volumi restano.
set -u
D="$(cd "$(dirname "$0")/.." && pwd)/docker"
RETE=ragdemo-net
for c in ragdemo-n8n ragvec-mongod ragdemo-ollama ragdemo-ftp; do
  docker network disconnect "$RETE" "$c" 2>/dev/null || true
done
for s in n8n mongodb ollama ftp; do
  (cd "$D/$s" && docker compose down)
done
docker network rm "$RETE" >/dev/null 2>&1 || true
