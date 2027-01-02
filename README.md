# Kursauswertung (vibe.d)

Voraussetzungen: D-Compiler (DMD oder LDC), dub, SQLite- und OpenSSL-Entwicklerpakete.
Debian/Ubuntu: `sudo apt install libsqlite3-dev libssl-dev`

    dub test                              # Unit-Tests
    dub build && tests/server_test.sh     # Zugangsschutz am laufenden Server
    dub run                               # http://127.0.0.1:8080

CSV: Spalten `Datum;Schlusskurs` (deutsch) oder `Date,Close` (englisch).
Der Yahoo-Abruf (Tageskurse ab 1.1.2000) nutzt eine inoffizielle Schnittstelle ohne Garantie.
Tabler, htmx und Chart.js liegen in `public/vendor/` und kommen vom Dienst selbst.
Weitere Dokumente: [docs/uml.md](docs/uml.md), [docs/naf.md](docs/naf.md).

## Anmeldung und Benutzer (Servervariante)

Ohne Anmeldung sind nur die Anmeldeseite und `/static/` erreichbar. Die Desktop-Variante hat keine
Anmeldung und ist dafür immer nur lokal erreichbar.

Beim ersten Start entsteht der Benutzer `admin`. Sein Kennwort steht einmalig in der Ausgabe
(bei systemd: `journalctl -u kursauswertung`), oder man gibt es mit `ADMIN_KENNWORT` vor.
Es sollte danach unter „Konto“ geändert werden.

| Rolle | darf |
|---|---|
| benutzer | alle Kurse und die gemeinsame Watchlist sehen und ändern, eigenes Konto |
| admin | zusätzlich Benutzer anlegen, sperren, löschen, Rollen und Kennwörter setzen |

- Kennwort vergessen: `./d-stocks kennwort admin` setzt ein neues und gibt es aus. Dabei dieselben Umgebungsvariablen
  (`DB`, `SPEICHER`) wie der Dienst verwenden; bei `SPEICHER=datei` den Dienst vorher anhalten.
- Sitzungen gelten 12 Stunden (`SITZUNG_STUNDEN`) und enden bei jedem Neustart des Dienstes.
- Nach fünf Fehlversuchen ist die Anmeldung je Name und Herkunft fünf Minuten gesperrt.
- Kennwörter werden mit scrypt gespeichert, bei SQLite in der Tabelle `benutzer` der Kursdatenbank.
  Wer `kurse.db` weitergibt, gibt auch diese Hashes weiter.
- Skripte, Excel und KI-Assistenten verwenden einen API-Schlüssel von der Seite „Konto“:
  `Authorization: Bearer dst_…`. Für OData in Excel oder Power BI: Anmeldeart „Basic“, der Schlüssel als Kennwort.

## Einstellungen

Umgebungsvariablen haben Vorrang vor `config/default.json` (anderer Pfad: `CONFIG`).

| Variable | Vorgabe | Bedeutung |
|---|---|---|
| `PORT`, `BIND` | 8080, 127.0.0.1 | Adresse; Desktop immer 127.0.0.1 |
| `SPEICHER`, `DB` | sqlite, kurse.db | siehe „Varianten und Speicher“ |
| `BENUTZER_DB` | benutzer.json | Benutzer bei `SPEICHER=datei` |
| `TLS_CERT`, `TLS_KEY` | leer | HTTPS |
| `COOKIE_SECURE` | false | hinter einem HTTPS-Proxy auf `true` setzen |
| `SITZUNG_STUNDEN` | 12 | Dauer einer Sitzung |
| `ADMIN_NAME`, `ADMIN_KENNWORT` | admin, erzeugt | nur beim ersten Start |

## Dauerbetrieb (systemd)

    dub build -b release
    sudo mkdir -p /opt/kursauswertung
    sudo cp -r d-stocks public config /opt/kursauswertung/
    sudo cp kursauswertung.service /etc/systemd/system/
    sudo systemctl daemon-reload && sudo systemctl enable --now kursauswertung

HTTPS: die auskommentierten Zeilen in der Service-Datei aktivieren.
Im Netz (`BIND`) nur mit HTTPS betreiben, sonst gehen Kennwörter unverschlüsselt über die Leitung.

## KI-Schnittstelle (MCP)

Endpunkt: `POST http://127.0.0.1:8080/mcp` (Streamable HTTP, nur lesend).
Werkzeuge: `symbole`, `auswertung`, `kurse`.

    claude mcp add --transport http kurse http://127.0.0.1:8080/mcp --header "Authorization: Bearer dst_…"

Die abgefragten Daten gehen an den Anbieter des verwendeten KI-Modells.

## Analyse

`GET /api/kurse/SAP.DE?von=2000-01-01&fenster=20` liefert zusätzlich `mittel`, `max`, `min`,
`vola` (p. a., 0.1 = 10 %) und `normiert` (erster Kurs im Zeitraum = 100).
Das Fenster zählt Handelstage.

## Aktienliste und Übersicht

Auf der Seite „Watchlist“ Symbole (Yahoo-Schreibweise, z. B. `SAP.DE`) durch Komma, Leerzeichen oder Zeilenumbruch getrennt
eingeben und „Liste übernehmen und abrufen“ wählen. Die Liste ist zugleich die Watchlist.
Die Tabelle zeigt die Veränderung über 5, 10, 20, 50, 100 und 200 Handelstage.

Sind schon mehr als 200 Kurse gespeichert, werden nur neuere ergänzt. Ändert Yahoo die bereinigten
Kurse rückwirkend (Dividende, Splitt), wird die Historie des Symbols neu geladen.
Die App aktualisiert beim Start und danach alle 24 Stunden.

    curl -H "Authorization: Bearer dst_…" -X POST --data-binary @aktien.txt http://127.0.0.1:8080/api/watchlist
    curl -H "Authorization: Bearer dst_…" -X POST http://127.0.0.1:8080/api/abruf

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

Die Schwellen stehen in `source/uim/myapp/domain/services/handelssimulation.d`. Nach einer Änderung dort `DELETE FROM norm;`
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

    source/app.d                     Verdrahtung
    source/uim/myapp/domain/         Kennzahlen, Simulation, Benutzer; ohne Framework
    source/uim/myapp/ports/          Verträge: usecases (treibend), repositories, gateways, services (getrieben)
    source/uim/myapp/application/    Anwendungsfälle, DTOs, Anmeldebremse
    source/uim/myapp/infrastructure/ Einstellungen, scrypt und JWT, Yahoo-Client, Tagesabruf
    source/uim/myapp/persistence/    SQLite, JSON-Datei, Arbeitsspeicher
    source/uim/myapp/presentation/   web, rest, odata, mcp, http (Router, Zugangsschutz), webview, cli
    views/                           Diet-Vorlagen, eine je Seite; views/teile sind Antworten für htmx
    public/                          Assets unter /static/

Der Zugangsschutz hängt an der Reihenfolge in `presentation/http/server.d`: Alles, was nach
`zugang.pruefen` eingetragen wird, verlangt eine Anmeldung.

## Varianten und Speicher

    dub run                      # reiner Server
    dub run --config=desktop     # Fenster; benötigt installierte libwebview
    SPEICHER=memory dub run      # flüchtig
    SPEICHER=datei dub run       # kurse.json
    SPEICHER=sqlite dub run      # kurse.db (Standard)

Die systemd-Datei gehört zur Servervariante. Immer im Projektordner starten (public/, config/).
