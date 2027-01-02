# Architekturbeschreibung nach NAF v4

## C1 Fähigkeiten

Tageskurse sammeln, Kennzahlen und gleitende Reihen berechnen, eine Handelsregel simulieren,
Ergebnisse als Oberfläche und Schnittstelle bereitstellen, Zugang auf Benutzer beschränken.

## S1 Dienste

| Dienst | Zugang | Schutz (Servervariante) |
|---|---|---|
| Weboberfläche | `/`, `/analyse`, `/vergleich`, `/kurse`, `/watchlist`, `/hilfe`, `/konto` | Sitzung |
| Benutzerverwaltung | `/benutzer` | Sitzung, Rolle admin |
| REST | `/api` | Sitzung oder API-Schlüssel |
| OData v4, lesend | `/odata` | Sitzung oder API-Schlüssel (Bearer, Basic) |
| MCP, lesend | `/mcp` | Sitzung oder API-Schlüssel |

## L2 Logisches Szenario

Tagesabruf oder Benutzer lösen den Abruf aus → Yahoo liefert Kurse → der Anwendungskern speichert sie,
berechnet abhängige Tage neu und simuliert → Seiten und Schnittstellen lesen das Ergebnis.

## P2 Ressourcenstruktur

- **Server**: ein Prozess (vibe.d), Speicher als SQLite, JSON-Datei oder flüchtig; optional systemd und HTTPS
- **Desktop**: derselbe Kern mit WebView-Fenster, nur 127.0.0.1, ohne Anmeldung
- **Extern**: Yahoo Finance, ausgehend per HTTPS

## P7 Daten

`kurs`, `watchlist`, `calculations`, `norm`, `trade`, `results` (siehe README) und
`benutzer` (Name, Rolle, Status, scrypt-Hash, Sitzungskennung, Fingerabdruck des API-Schlüssels).

## A1 Annahmen

- Kurse und Watchlist sind für alle Benutzer gemeinsam.
- Es läuft ein Prozess je Datenbank: Sitzungsschlüssel und Anmeldebremse liegen im Arbeitsspeicher.
- Im Netz schützt HTTPS die Kennwörter, im Dienst selbst oder durch einen Proxy.
