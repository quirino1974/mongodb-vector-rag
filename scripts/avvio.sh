#!/usr/bin/env bash
# Avvio del laboratorio. Al primo avvio crea le password, scarica immagini e modelli.
set -eu
BASE="$(cd "$(dirname "$0")/.." && pwd)"
D="$BASE/docker"
RETE=ragdemo-net
MODELLI="qwen2.5:7b-instruct-q4_0 nomic-embed-text"

docker info >/dev/null 2>&1 || { echo "[ERRORE] Docker non e' disponibile."; exit 1; }

password() { LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 32 || true; }
if [ ! -f "$D/mongodb/.env" ]; then
  (umask 077; printf 'MONGO_ROOT_PASSWORD=%s\nMONGOT_PASSWORD=%s\n' "$(password)" "$(password)" > "$D/mongodb/.env")
  echo "[OK] password di MongoDB create in docker/mongodb/.env"
fi
if [ ! -f "$D/ftp/.env" ]; then
  (umask 077; printf 'FTP_PASS=%s\n' "$(password)" > "$D/ftp/.env")
  echo "[OK] password FTP creata in docker/ftp/.env"
fi

mkdir -p "$D/n8n/data" "$D/ollama/data" "$D/ftp/data"
[ -f "$D/ftp/data/doc.txt" ] || cp "$BASE/dati-prova/doc.txt" "$D/ftp/data/doc.txt"

for s in n8n mongodb ollama ftp; do
  echo "[INFO] Avvio $s..."
  (cd "$D/$s" && docker compose up -d)
done

docker network inspect "$RETE" >/dev/null 2>&1 || docker network create "$RETE" >/dev/null
for c in ragdemo-n8n ragvec-mongod ragdemo-ollama ragdemo-ftp; do
  docker network connect "$RETE" "$c" 2>/dev/null || true
done

for m in $MODELLI; do
  echo "[INFO] Scarico il modello $m (la prima volta richiede tempo)"
  docker exec ragdemo-ollama ollama pull "$m"
done

echo; docker ps --filter name=ragdemo- --filter name=ragvec- --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
echo; echo "n8n: http://localhost:5678"
echo "Primo avvio: lancia ora ./scripts/configura.sh"
