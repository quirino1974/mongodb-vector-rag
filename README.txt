LABORATORIO MONGODB VECTOR SEARCH + RAG CON N8N E OLLAMA
Autore: Quirino Scaramastra

COSA FA
Un sistema RAG che gira tutto in locale con Docker. Un documento viene letto da
un server FTP, trasformato in vettori e salvato in MongoDB. Quando si fa una
domanda in chat:

  1. n8n cerca la stessa domanda nella cache (collezione "cache" di MongoDB);
  2. se la trova, risponde dalla cache senza usare il modello;
  3. se non la trova, il modello interroga il database vettoriale e risponde in
     base ai passaggi trovati;
  4. la risposta viene salvata in cache solo se il modello ha davvero eseguito
     una ricerca.

Componenti:
  n8n 2.30.5                    flusso e chat
  MongoDB 8.2 Community         documenti, vettori, cache, memoria della chat
  mongot 1.70.1                 Vector Search in locale
  Ollama 0.32.0                 qwen2.5:7b-instruct-q4_0 e nomic-embed-text
  FTP (vsftpd su Ubuntu 26.04)  sorgente dei documenti

IMPORTANTE: KERNEL LINUX
MongoDB indica come incompatibili i kernel Linux dalla versione 6.19 alla 7.0.13.
L'immagine usata dal laboratorio su questi kernel non parte. Vale anche per il
kernel della macchina virtuale di Docker Desktop. Controllare prima:

  docker info --format '{{.KernelVersion}}'

Note ufficiali:
  https://www.mongodb.com/docs/manual/administration/production-notes/

INSTALLAZIONE E PRIMO AVVIO
Prima leggere PREREQUISITES.txt.

  git clone https://github.com/quirino1974/mongodb-vector-rag.git
  cd mongodb-vector-rag
  ./scripts/avvio.sh
  ./scripts/configura.sh

avvio.sh crea al primo avvio password casuali in docker/mongodb/.env e
docker/ftp/.env, avvia i container e scarica i modelli.
configura.sh si lancia una volta: crea collezioni e indici, le tre credenziali di
n8n e importa il flusso.

USO
1. Aprire http://localhost:5678 e creare l'account locale di n8n.
2. Aprire il flusso "Test MongoDB VectorStore MongoDB cache MongoDB".
3. Caricamento del documento: eseguire il flusso dal nodo manuale
   "When clicking Execute workflow". Viene letto il file doc.txt dall'FTP.
4. Domande: aprire la chat del flusso (Open chat).
5. Provare:
     Qual e' la parola di controllo del documento di prova?   (GIRASOLE-42)
     Quante dimensioni hanno i vettori di nomic-embed-text?   (768)
   Ripetere la stessa domanda: la risposta arriva dalla cache.

Per usare un proprio documento sostituire docker/ftp/data/doc.txt (file di
testo) ed eseguire di nuovo il caricamento. Non caricare dati riservati.
Ogni esecuzione aggiunge nuovi blocchi, anche se il documento e' lo stesso.

INDIRIZZI (raggiungibili solo dal proprio computer)
  n8n        http://localhost:5678
  Ollama     http://localhost:21434
  MongoDB    localhost:37017   utente admin, password in docker/mongodb/.env
  FTP        localhost:21      utente utente_ftp, password in docker/ftp/.env
  mongot     37028 (gRPC), 18080 (stato), 19946 (metriche)

Dentro n8n gli host sono ragvec-mongod, ragdemo-ollama e ragdemo-ftp.
L'FTP in modo passivo e' pensato per n8n sulla rete del laboratorio.

ARRESTO E RIAVVIO
  ./scripts/stop.sh      ferma i container; dati e volumi restano
  ./scripts/avvio.sh     riavvia

Per cancellare tutto: dopo stop.sh eliminare i volumi che iniziano con
mongo-rag-vector_ (docker volume ls), le cartelle docker/*/data e i file .env.

COSA ASPETTARSI
- Su sola CPU le risposte sono lente: nelle prove da circa 100 secondi a oltre
  5 minuti. Dalla cache meno di un secondo.
- La cache riconosce solo la stessa domanda scritta nello stesso modo. Le voci
  scadono dopo 24 ore: dopo aver cambiato i documenti una risposta vecchia puo'
  restare fino alla scadenza. Viene salvata anche la risposta "non ho trovato".
- Il modello puo' sbagliare, anche nella riga Fonte: controllare le risposte.
- La categoria del documento e' ricavata dal modello e puo' risultare
  "impossibile".
- Il laboratorio e' fatto per studiare, non per la produzione.
