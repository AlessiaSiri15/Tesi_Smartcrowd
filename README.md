# Tesi Smartcrowd
Alessia Sirianni -
Corso di Laboratorio di applicazioni mobili 2025/2026

## Guida alla Configurazione e Test Locale
Per testare correttamente il flusso di assegnazione e svolgimento delle missioni tra il backend e l'applicazione mobile, seguire attentamente la procedura sotto indicata.

### 1. Avvio del Server Backend
Seguire le istruzioni presenti nella repository Git ufficiale per ottenere e avviare il server: [SmartCrowd GitHub Repository.](https://github.com/stradivarius/SmartCrowd/tree/main)

### 2. Configurazione e Riuso dell'Utente (MongoDB)
Nota importante per i test ripetuti: Prima di effettuare una nuova campagna o se si vuole riprovare lo stesso QR code con lo stesso utente, bisogna ricordarsi di aprire MongoDB e impostare su false i job dell'utente che si trovano nello stato readyToRate. Questo perché ogni utente, prima di poter partecipare a un'altra campagna SmartCrowd, deve prima ricevere l'esito della campagna precedente.

### 3. Simulazione dell'Ingaggio tramite Sandbox Microworkers
Aprire l'ambiente Sandbox di Microworkers ed effettuare l'accesso.

Entrare all'interno della campagna desiderata. Durante l'operazione comparirà un errore contenente un URL simile al seguente:

* https://localhost:3000/campaignSelect?campaignId=7452557bc4db&workerId=DummyWorkerId&slotId=DummySlotId&randKey=DummyRandomKey

Prendere questo link, sostituire la parte relativa a workerId con il proprio identificativo reale e sostituire DummyWorkerId con un numero.

Incollare il link modificato nel browser per accettare ufficialmente la task.

### 4. Aggiornamento del Database e Generazione del QR Code
Verificare sul database MongoDB che nella collezione dei jobs sia comparso un nuovo record in cui il campo campaignId risulta impostato a null.

Sostituire quel valore null in ObjectId inserendo manualmente l'ID corretto della campagna.

Infine, per ottenere il QR code da scannerizzare con l'applicazione mobile, utilizzare il link formattato con i campi corretti:

* https://localhost:3000/sensorCollectQR?campaignId=7452557bc4db&slotId=DummySlotId&workerId=DummyWorker

Generare il QR code corrispondente a questo URL e inquadrarlo con il modulo di scansione dell'app mobile per iniziare la missione sul campo.
