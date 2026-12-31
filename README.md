# Kursauswertung (vibe.d)

Voraussetzungen: D-Compiler (DMD oder LDC), dub, SQLite- und OpenSSL-Entwicklerpakete.
Debian/Ubuntu: `sudo apt install libsqlite3-dev libssl-dev`

    dub test   # Tests der Kennzahlen
    dub run    # http://127.0.0.1:8080

CSV: Spalten `Datum;Schlusskurs` (deutsch) oder `Date,Close` (englisch).
Der Yahoo-Abruf (Tageskurse ab 1.1.2000) nutzt eine inoffizielle Schnittstelle ohne Garantie.
Die Oberfläche lädt Tabler und Chart.js vom CDN (Internet nötig).

## Dauerbetrieb (systemd)

    dub build -b release
    sudo mkdir -p /opt/kursauswertung
    sudo cp -r kursauswertung public /opt/kursauswertung/
    sudo cp kursauswertung.service /etc/systemd/system/
    sudo systemctl daemon-reload && sudo systemctl enable --now kursauswertung

HTTPS: die auskommentierten Zeilen in der Service-Datei aktivieren.
Die App hat keine Anmeldung; deshalb nicht ungeschützt per BIND im Netz freigeben.

## KI-Schnittstelle (MCP)

Endpunkt: `POST http://127.0.0.1:8080/mcp` (Streamable HTTP, nur lesend).
Werkzeuge: `symbole`, `auswertung`, `kurse`.

    claude mcp add --transport http kurse http://127.0.0.1:8080/mcp

Die abgefragten Daten gehen an den Anbieter des verwendeten KI-Modells.

## Analyse

`GET /api/kurse/SAP.DE?von=2000-01-01&fenster=20` liefert zusätzlich `mittel`, `max`, `min`,
`vola` (p. a., 0.1 = 10 %) und `normiert` (erster Kurs im Zeitraum = 100).
Das Fenster zählt Handelstage.

## Aktienliste und Übersicht

Symbole (Yahoo-Schreibweise, z. B. `SAP.DE`) durch Komma, Leerzeichen oder Zeilenumbruch getrennt
eingeben und „Liste übernehmen und abrufen“ wählen. Die Liste ist zugleich die Watchlist.
Die Tabelle zeigt die Veränderung über 5, 10, 20, 50, 100 und 200 Handelstage.

Sind schon mehr als 200 Kurse gespeichert, werden nur neuere ergänzt. Ändert Yahoo die bereinigten
Kurse rückwirkend (Dividende, Splitt), wird die Historie des Symbols neu geladen.
Die App aktualisiert beim Start und danach alle 24 Stunden.

    curl -X POST --data-binary @aktien.txt http://127.0.0.1:8080/api/watchlist
    curl -X POST http://127.0.0.1:8080/api/abruf

## Tabelle `calculations`

Je Symbol und Handelstag eine Zeile, Zeiträume n = 1, 5, 10, 20, 50, 100, 200 Handelstage:

    pct_n   Veränderung gegenüber dem Schlusskurs vor n Tagen in Prozent (1.5 = 1,5 %)
    min_n   niedrigster der letzten n Schlusskurse einschließlich dieses Tages
    max_n   höchster der letzten n Schlusskurse einschließlich dieses Tages

`NULL` bedeutet: Die Reihe ist an diesem Tag noch zu kurz. Die App rechnet bei jeder Kursänderung
neu und ergänzt fehlende Zeilen beim Start. Kurse deshalb nicht direkt per SQL ändern.
Das gilt auch für die Tabellen `norm`, `trade` und `results`.

    sqlite3 kurse.db "SELECT datum, pct_5, min_5, max_5 FROM calculations WHERE symbol='SAP' ORDER BY datum DESC LIMIT 5"

## Handelssimulation: `norm`, `trade`, `results`

`norm_n` (n = 5, 10, 20, 50, 100, 200 Handelstage) ist die Lage des Schlusskurses zwischen
`min_n` (0) und `max_n` (1); `NULL`, wenn die Reihe zu kurz ist oder Minimum und Maximum gleich sind.

Regeln, für jeden Zeitraum (`periode`) getrennt und mit höchstens einer Position:

- Kaufsignal bei `norm_n` = 0, Verkaufssignal bei `norm_n` = 1
- Ausführung zum Schlusskurs des nächsten Handelstags, denn das Signal steht erst nach Börsenschluss fest
- Signale zählen erst, wenn vor dem Tag mindestens 200 Kurse vorliegen
- ohne Gebühren, Spread und Steuern; gehandelt wird je ein Stück

`trade`: ein Kauf mit zugehörigem Verkauf je Zeile. Ohne `verkauf_datum` ist die Position noch offen.

`results`, je Symbol und Periode:

    trades, gewinner, verlierer   abgeschlossene Trades
    gewinn                        Summe der Gewinne je Stück in Kurswährung
    summe_pct                     Summe der Gewinne in Prozent
    gesamt_pct                    Gewinn in Prozent, wenn der Erlös jeweils neu angelegt wird
    offen_pct                     Buchgewinn der offenen Position, nicht in den Summen enthalten
    halten_pct                    Vergleich: am ersten möglichen Tag kaufen und halten

Die Schwellen stehen in `source/domain/analyse.d`. Nach einer Änderung dort `DELETE FROM norm;`
ausführen, dann rechnet der nächste Start alles neu.

## REST

    GET            /api/veraenderungen
    POST           /api/watchlist                 Symbolliste als Text
    POST           /api/abruf                     alle Symbole aktualisieren
    GET            /api/symbole
    GET            /api/kurse/{symbol}?von=&bis=&fenster=
    POST           /api/kurse/{symbol}            {"datum":"2026-12-23","schluss":101.5}
    GET PUT DELETE /api/kurse/{symbol}/{datum}

## OData v4 (nur lesend)

    /odata/$metadata
    /odata/Kurse?$filter=Symbol eq 'SAP.DE' and Datum ge 2020-01-01&$orderby=Datum desc&$top=10&$count=true

`$filter` mit Symbol ist Pflicht; je Antwort höchstens 5000 Zeilen (`@odata.nextLink`).

## Architektur (clean-hexagonal)

    source/domain/       Kennzahlen, ohne Framework
    source/ports.d       KursSpeicher, KursQuelle
    source/application/  Anwendungsfälle
    source/adapters/     web, odata, mcp (treibend); sqlite, memory, quellen (getrieben)
    source/app.d         Verdrahtung

## Varianten und Speicher

    dub run                      # reiner Server
    dub run --config=desktop     # Fenster; benötigt installierte libwebview
    SPEICHER=memory dub run      # flüchtig
    SPEICHER=datei dub run       # kurse.json
    SPEICHER=sqlite dub run      # kurse.db (Standard)

Die systemd-Datei gehört zur Servervariante. Immer im Projektordner starten (public/).
