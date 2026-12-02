Vesuvia 🚆
App iOS in SwiftUI per consultare gli orari della Circumvesuviana (rete ferroviaria campana, gestita da EAV). L'app carica i dati in formato GTFS inclusi nel bundle e permette di cercare corse tra due fermate, mostrando sia tratte dirette che soluzioni con un cambio.

✨ Funzionalità
🔍 Ricerca per fermate con picker ricercabile e matching fuzzy per parole

🔄 Scambio rapido partenza/arrivo con un tap

📅 Selezione data e ora di partenza

🚉 Corse dirette mostrate con priorità assoluta

🔁 Soluzioni con 1 cambio (solo se non esistono dirette), con vincoli di attesa (3–60 min)

🧾 Dettaglio corsa con timeline completa delle fermate, tempi di percorrenza e attese ai cambi

🧲 Quick Search flottante (Liquid Glass) che appare scrollando i risultati

📳 Feedback aptico al tap su una corsa

🌗 Supporto Dark Mode nativo con stile Liquid Glass (iOS 26+)

🧱 Architettura
text
VesuviaApp.swift        → Entry point
ContentView.swift       → UI principale (ricerca, risultati, dettagli, picker)
GTFSLoader.swift        → Parsing dei file GTFS e indicizzazione
TripFinder.swift        → Algoritmo di ricerca corse (dirette + cambi)
Models.swift            → Struct di dominio (Stop, Route, Trip, ecc.)
gtfs/                   → Cartella con i file GTFS (.txt)
Flusso dati
GTFSLoader.shared al primo avvio legge dalla cartella gtfs/ i file stops.txt, routes.txt, calendar.txt, calendar_dates.txt, trips.txt e stop_times.txt.

I dati vengono filtrati: solo route_type == 2 (treni) e vengono esclusi bus/metro/altre compagnie tramite una blacklist di keyword (Cumana, Flegrea, Alifana, ANM, ecc.).

Le fermate non raggiunte da nessuna corsa vengono scartate.

TripFinder.cerca(...) calcola:

prima tutte le corse dirette che servono from prima di to con partenza ≥ orario scelto;

se non ce ne sono, esplora le corse che passano per la destinazione e le combina con una prima tratta via indice inverso toIndex.

Il risultato è un array di DepartureResult, ognuno contenente 1 o 2 TripLeg.

📦 Formato GTFS atteso
Nella cartella gtfs/ del bundle devono essere presenti i seguenti file (formato standard GTFS):

File	Colonne usate
stops.txt	stop_id, stop_name
routes.txt	route_id, agency_id, route_type, route_short_name, route_long_name
calendar.txt	service_id, start_date, end_date, monday…sunday
calendar_dates.txt	service_id, date, exception_type
trips.txt	trip_id, route_id, service_id, trip_headsign
stop_times.txt	trip_id, stop_id, arrival_time, departure_time, stop_sequence
⚠️ Il parser è minimal: gestisce virgolette e virgole, ma non supporta campi multilinea. I file devono essere in UTF-8.

Per aggiornare gli orari basta sostituire i file nella cartella gtfs/ e ricompilare l'app.

🚀 Build & Run
Requisiti:

Xcode 26+ (usa .glassEffect, .buttonStyle(.glassProminent), .sensoryFeedback)

iOS 26+

Swift 5.9+

Passi:

bash
git clone <repo-url>
cd Vesuvia
open Vesuvia.xcodeproj
Assicurati che la cartella gtfs/ sia inclusa nel Copy Bundle Resources del target (deve essere trattata come cartella di riferimento, non come gruppo). Poi esegui su simulatore o dispositivo reale.

🔍 Logica di ricerca in dettaglio
Corse dirette
Per ogni trip attivo nel giorno selezionato:

si verifica che contenga entrambe le fermate e che iTo > iFrom;

si scarta se departure < oraMin;

si deduplica per chiave (departureTime, arrivalTime) così l'utente non vede doppioni identici.

Se esiste almeno una diretta, le soluzioni con cambio non vengono calcolate (per performance e chiarezza UX).

Soluzioni con un cambio
Si costruisce un indice inverso toIndex[stopId] con tutte le corse che, passando per quella fermata, proseguono verso la destinazione.

Per ogni corsa trip1 dalla partenza, si esplorano le fermate intermedie i:

si esclude la destinazione stessa e la partenza;

si limita la durata della prima tratta a 120 min (maxFirstLegDuration);

per ogni candidato trip2 si verifica un buffer di attesa tra minTransferBuffer = 3 e maxTransferBuffer = 60 minuti.

Anche qui deduplica per (departureTime, arrivalTime).

Ordinamento finale: prima per orario di partenza, poi per durata totale.

🎨 UI/UX
Layout basato su card glassmorphiche con bordi luminosi a gradiente.

Il pulsante Cerca usa .glassProminent con tint rosso (colore brand Circumvesuviana).

Una chip flottante in basso appare quando l'utente scrolla i risultati (>100pt), per riaprire il pannello di modifica ricerca.

Il dettaglio corsa è presentato in una .sheet con detents [.medium, .large] e drag indicator.

Timeline grafica delle fermate con pallini evidenziati per partenza/arrivo.

🧪 Testing manuale consigliato
Ricerca diretta: es. Napoli Porta Nolana → Sorrento in un orario di punta.

Ricerca con cambio: es. una coppia di fermate servite solo da linee diverse (es. Poggiomarino → Torre Annunziata se non coperte direttamente).

Verifica filtri: assicurarsi che non compaiano corse Cumana, Flegrea, Alifana o bus.

Quick Search: scrolla i risultati e verifica la comparsa della chip in basso.

Cambio giorno: scegli una domenica e verifica che le corse festive siano diverse.

Cambio con attesa fuori soglia: cerca un orario con cambio > 60 min → non deve comparire.

⚠️ Limitazioni note
Supporto massimo 1 cambio per viaggio.

Ricerca basata solo su orari di oggi/giorno selezionato (nessuna gestione di corse notturne oltre la mezzanotte, salvo il padding +1440 nei calcoli di durata).

Nessuna cache persistente: il GTFS viene ricaricato ad ogni avvio (ma è molto veloce grazie al parsing sincrono in loadAll()).

Nessuna gestione di real-time (ritardi, cancellazioni). Solo orari programmati.

L'ordinamento stops in loadAll() richiede che tutte le fermate usate siano nel file stops.txt.

🗺️ Roadmap ideale
□ Supporto a 2+ cambi
□ Cache su disco del GTFS parsato
□ Integrazione GTFS-RT per ritardi in tempo reale
□ Preferiti (fermate/corse ricorrenti)
□ Widget per la prossima corsa
□ Localizzazione EN
📜 Licenza
Progetto personale a scopo dimostrativo/uso privato. I dati GTFS sono di proprietà di EAV – Ente Autonomo Volturno e vengono usati solo per consultazione. Il nome Vesuvia e il branding sono originali di questo progetto.

🙏 Crediti
Dati orari: EAV (formato GTFS)