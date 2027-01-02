#!/usr/bin/env bash
# Prüft den Zugangsschutz am laufenden Server, mit leerer Datenbank in einem Temp-Ordner.
# Aufruf im Projektordner nach „dub build“: tests/server_test.sh
set -u
T=$(mktemp -d); PORT=${PORT:-18080}; U=http://127.0.0.1:$PORT; KW=test-kennwort-1
PORT=$PORT SPEICHER=sqlite DB=$T/kurse.db ADMIN_KENNWORT=$KW ./d-stocks >"$T/log" 2>&1 & P=$!
trap 'kill $P; wait $P 2>/dev/null; rm -r "$T"' EXIT
for _ in $(seq 50); do curl -s -o /dev/null $U/anmelden && break; sleep 0.1; done
fehler=0
pruefe() { # Name, erwarteter Status, curl-Argumente
  local n=$1 soll=$2 ist; shift 2
  ist=$(curl -s -o "$T/body" -w '%{http_code}' "$@")
  if [ "$ist" = "$soll" ]; then echo "ok      $n"; else echo "FEHLER  $n: $ist statt $soll"; head -c 300 "$T/body"; echo; fehler=1; fi
}
enthaelt() { if grep -q -- "$2" "$T/body"; then echo "ok      $1"; else echo "FEHLER  $1"; fehler=1; fi; }

for p in / /analyse /vergleich /kurse /watchlist /hilfe /benutzer /konto /gibtsnicht; do pruefe "ohne Anmeldung $p" 303 $U$p; done
for p in /api/symbole /api/uebersicht '/odata/' '/odata/Symbole' /mcp; do pruefe "ohne Anmeldung $p" 401 $U$p; done
pruefe "ohne Anmeldung schreiben" 401 -X POST -d A $U/api/watchlist
pruefe "ohne Anmeldung htmx" 401 -H 'HX-Request: true' -X POST $U/web/benutzer/anlegen
pruefe "gefälschtes Cookie" 401 -b sitzung=a.b.c $U/api/symbole
pruefe "Pfadtrick" 303 --path-as-is $U/static/../benutzer
pruefe "Assets öffentlich" 200 $U/static/vendor/htmx.min.js
pruefe "Ausbruch aus public" 303 --path-as-is $U/static/../../dub.sdl

pruefe "falsches Kennwort" 401 -d 'name=admin&kennwort=falsch' $U/anmelden
pruefe "fremde Herkunft" 403 -H 'Origin: https://boese.example' -d "name=admin&kennwort=$KW" $U/anmelden
pruefe "Anmeldung" 303 -c "$T/admin" -d "name=admin&kennwort=$KW" $U/anmelden
for p in / '/?spalte=2&ab=1' /analyse /vergleich /kurse '/kurse?symbol=A' /watchlist /hilfe /benutzer /konto; do pruefe "Admin $p" 200 -b "$T/admin" "$U$p"; done
pruefe "ungültige Sortierung" 400 -b "$T/admin" "$U/?spalte=99"
pruefe "CSRF mit Cookie" 403 -b "$T/admin" -H 'Sec-Fetch-Site: cross-site' -d 'name=x' $U/web/benutzer/loeschen

pruefe "Kurs speichern" 200 -b "$T/admin" -d 'symbol=test&datum=2025-01-02&schluss=10.5' $U/web/kurse/speichern
pruefe "Kurs speichern" 200 -b "$T/admin" -d 'symbol=test&datum=2025-01-03&schluss=11' $U/web/kurse/speichern
enthaelt "Kurs in der Liste" 2025-01-03
printf 'Datum;Schlusskurs\n6.1.2025;12,5\n' > "$T/k.csv"
pruefe "CSV-Import" 200 -b "$T/admin" -F symbol=TEST -F csv=@"$T/k.csv" $U/web/kurse/csv
enthaelt "CSV-Kurs in der Liste" 12.50
pruefe "Analyse per REST" 200 -b "$T/admin" "$U/api/kurse/TEST?fenster=2"
pruefe "Ungültiges Symbol" 400 -b "$T/admin" -d 'symbol=<b>&datum=2025-01-02&schluss=1' $U/web/kurse/speichern

pruefe "Benutzer anlegen" 200 -b "$T/admin" -d 'name=eva&kennwort=evas-kennwort&rolle=benutzer' $U/web/benutzer/anlegen
pruefe "Kennwort zu kurz" 400 -b "$T/admin" -d 'name=kai&kennwort=kurz&rolle=benutzer' $U/web/benutzer/anlegen
pruefe "letzter Admin" 400 -b "$T/admin" -d 'name=admin' $U/web/benutzer/loeschen
pruefe "Eva meldet sich an" 303 -c "$T/eva" -d 'name=eva&kennwort=evas-kennwort' $U/anmelden
pruefe "Eva sieht Kurse" 200 -b "$T/eva" $U/kurse
pruefe "Eva ohne Verwaltung" 403 -b "$T/eva" $U/benutzer
pruefe "Eva macht sich nicht zum Admin" 403 -b "$T/eva" -d 'name=eva&rolle=admin' $U/web/benutzer/rolle
pruefe "Schlüssel erzeugen" 200 -b "$T/eva" -X POST $U/web/konto/schluessel
S=$(grep -o 'dst_[0-9a-f]*' "$T/body")
pruefe "Schlüssel REST" 200 -H "Authorization: Bearer $S" $U/api/symbole
pruefe "Schlüssel OData Basic" 200 -u "eva:$S" "$U/odata/Symbole"
pruefe "Schlüssel MCP" 200 -H "Authorization: Bearer $S" -H 'Content-Type: application/json' -d '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' $U/mcp
pruefe "Schlüssel nicht für Seiten" 303 -H "Authorization: Bearer $S" $U/konto
pruefe "Eva sperren" 200 -b "$T/admin" -d 'name=eva' $U/web/benutzer/sperren
pruefe "gesperrt: Sitzung" 401 -b "$T/eva" $U/api/symbole
pruefe "gesperrt: Schlüssel" 401 -H "Authorization: Bearer $S" $U/api/symbole
pruefe "Kennwort ändern" 200 -b "$T/admin" -c "$T/neu" -d "bisher=$KW&neu=neues-kennwort" $U/web/konto/kennwort
pruefe "alte Sitzung beendet" 401 -b "$T/admin" $U/api/symbole
pruefe "neue Sitzung gilt" 200 -b "$T/neu" $U/api/symbole
pruefe "Abmelden" 303 -b "$T/neu" -X POST $U/abmelden
pruefe "nach dem Abmelden" 401 -b "$T/neu" $U/api/symbole
for _ in 1 2 3 4 5; do curl -s -o /dev/null -d 'name=admin&kennwort=falsch' $U/anmelden; done
pruefe "Bremse" 429 -d 'name=admin&kennwort=neues-kennwort' $U/anmelden
grep -iE 'error|exception' "$T/log"
exit $fehler
