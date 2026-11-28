#!/usr/bin/env bash
# Da lanciare una volta dopo il primo avvio: indici di MongoDB, credenziali e flusso di n8n.
set -eu
BASE="$(cd "$(dirname "$0")/.." && pwd)"
D="$BASE/docker"
leggi() { grep "^$2=" "$1" | cut -d= -f2- | tr -d '\r'; }

echo "[INFO] Creo collezioni e indici"
docker exec -i ragvec-mongod sh -c 'cat > /tmp/indici.js' <<'JS'
const d = db.getSiblingDB('vectordb');
if (!d.getCollectionNames().includes('testcollection')) d.createCollection('testcollection');
const c = d.testcollection;
if (!c.getSearchIndexes().some(i => i.name === 'vector_index')) {
  c.createSearchIndex('vector_index', 'vectorSearch',
    { fields: [{ type: 'vector', path: 'embedding', numDimensions: 768, similarity: 'cosine' }] });
}
d.cache.createIndex({ cachekey: 1 }, { name: 'idx_cachekey' });
d.cache.createIndex({ datetime: 1 }, { name: 'ttl_datetime', expireAfterSeconds: 86400 });
let i;
for (let n = 0; n < 60; n++) {
  i = c.getSearchIndexes().find(x => x.name === 'vector_index');
  if (i && i.queryable) break;
  sleep(3000);
}
if (!i || !i.queryable) { print('indice vettoriale non pronto'); quit(1); }
print('indice vettoriale pronto');
JS
docker exec ragvec-mongod sh -c 'mongosh --quiet "mongodb://admin:$MONGODB_INITDB_ROOT_PASSWORD@localhost:27017/?authSource=admin" /tmp/indici.js'

echo "[INFO] Creo le credenziali in n8n"
MONGO_PW="$(leggi "$D/mongodb/.env" MONGO_ROOT_PASSWORD)"
FTP_PW="$(leggi "$D/ftp/.env" FTP_PASS)"
# il file con le password esiste solo dentro il container e viene cancellato subito
docker exec -i ragdemo-n8n sh -c 'umask 077; cat > /tmp/cred.json; r=0; n8n import:credentials --input=/tmp/cred.json || r=1; rm -f /tmp/cred.json; exit $r' <<JSON
[
 {"id":"A2d3p38PMYqIlOWN","name":"Ollama account","type":"ollamaApi",
  "data":{"baseUrl":"http://ragdemo-ollama:11434"}},
 {"id":"9EcDogE5W0axqLG2","name":"MongoDB account Local Vector Search","type":"mongoDb",
  "data":{"configurationType":"connectionString","database":"vectordb",
  "connectionString":"mongodb://admin:${MONGO_PW}@ragvec-mongod:27017/?authSource=admin&directConnection=true"}},
 {"id":"zZLlBBOzWEahuW8B","name":"FTP account","type":"ftp",
  "data":{"host":"ragdemo-ftp","port":21,"username":"utente_ftp","password":"${FTP_PW}"}}
]
JSON

echo "[INFO] Importo il flusso"
docker cp "$BASE/n8n/flusso-rag-mongodb.json" ragdemo-n8n:/tmp/flusso.json
docker exec ragdemo-n8n n8n import:workflow --input=/tmp/flusso.json
echo "[OK] Configurazione completata: apri http://localhost:5678"
