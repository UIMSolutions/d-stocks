/// Seiten rund um Kurse; Aktionen liefern HTML-Teile für htmx
module uim.myapp.presentation.web.seiten;
import std.algorithm, std.array, std.conv : to;
import std.file : readText;
import vibe.http.router, vibe.http.server;
import uim.myapp.application.dtos.kurse, uim.myapp.domain.exceptions.fehler, uim.myapp.domain.types.kurs;
import uim.myapp.presentation.http.anwendung, uim.myapp.presentation.http.csv, uim.myapp.presentation.http.zugang;
import uim.myapp.presentation.web.seite;

void registriereSeiten(URLRouter r, Anwendung app) {
    alias Anfrage = HTTPServerRequest;
    alias Antwort = HTTPServerResponse;
    auto kurse = app.auswertung;
    string symbol(scope Anfrage q) { return gueltigesSymbol(q.form.get("symbol", "")); }

    void verlauf(scope Antwort res, Meldung meldung) {
        const sortierung = Sortierung.init;
        auto indizes = kurse.indizes(), aktien = kurse.veraenderungen().sortiert(sortierung);
        res.render!("teile/verlauf_antwort.dt", indizes, aktien, perioden, sortierung, meldung);
    }
    void watchlist(scope Antwort res, Meldung meldung) {
        auto liste = kurse.watchlist();
        res.render!("teile/watchlist_antwort.dt", liste, meldung);
    }
    void kursliste(scope Antwort res, string symbol, Meldung meldung) {
        auto letzte = kurse.letzte(symbol, 30).reverse;
        res.render!("teile/kursliste_antwort.dt", symbol, letzte, meldung);
    }
    Meldung abrufen() {
        auto fehler = app.pflege.alleAbrufen().filter!(a => a.fehler.length).map!(a => a.symbol ~ " (" ~ a.fehler ~ ")");
        return fehler.empty ? Meldung("Kurse aktualisiert") : Meldung("Abruf fehlgeschlagen", fehler.join(", "), true);
    }

    r.get("/", (scope Anfrage q, scope Antwort res) {
        Sortierung sortierung;
        try sortierung = Sortierung(q.query.get("spalte", "-1").to!int, q.query.get("ab", "0") == "1");
        catch (Exception e) throw new Eingabefehler("Sortierung ungültig");
        if (sortierung.spalte < -1 || sortierung.spalte >= cast(int) perioden.length)
            throw new Eingabefehler("Sortierung ungültig");
        auto seite = Seite("Übersicht", "/", q.angemeldet);
        auto indizes = kurse.indizes(), aktien = kurse.veraenderungen().sortiert(sortierung);
        res.render!("uebersicht.dt", seite, indizes, aktien, perioden, sortierung);
    });
    r.post("/web/abruf", (scope Anfrage q, scope Antwort res) { verlauf(res, abrufen()); });

    r.get("/analyse", (scope Anfrage q, scope Antwort res) {
        auto seite = Seite("Analyse", "/analyse", q.angemeldet);
        auto symbole = kurse.symbole();
        res.render!("analyse.dt", seite, symbole);
    });
    r.get("/vergleich", (scope Anfrage q, scope Antwort res) {
        auto seite = Seite("Vergleich", "/vergleich", q.angemeldet);
        auto symbole = kurse.symbole();
        res.render!("vergleich.dt", seite, symbole);
    });
    r.get("/hilfe", (scope Anfrage q, scope Antwort res) {
        auto seite = Seite("Hilfe", "/hilfe", q.angemeldet);
        res.render!("hilfe.dt", seite);
    });

    r.get("/watchlist", (scope Anfrage q, scope Antwort res) {
        auto seite = Seite("Watchlist", "/watchlist", q.angemeldet);
        auto liste = kurse.watchlist();
        res.render!("watchlist.dt", seite, liste);
    });
    r.post("/web/watchlist/aufnehmen", (scope Anfrage q, scope Antwort res) {
        app.watchlist.aufnehmen(q.form.get("symbole", ""));
        watchlist(res, abrufen());
    });
    r.post("/web/watchlist/entfernen", (scope Anfrage q, scope Antwort res) {
        app.watchlist.vergessen(symbol(q));
        watchlist(res, Meldung("Gespeichert"));
    });

    r.get("/kurse", (scope Anfrage q, scope Antwort res) {
        auto seite = Seite("Kurse", "/kurse", q.angemeldet);
        auto symbole = kurse.symbole();
        const roh = q.query.get("symbol", "");
        const symbol = roh.length ? gueltigesSymbol(roh) : "";
        auto letzte = symbol.length ? kurse.letzte(symbol, 30).reverse : null;
        res.render!("kurse.dt", seite, symbole, symbol, letzte);
    });
    r.post("/web/kurse/abruf", (scope Anfrage q, scope Antwort res) {
        const s = symbol(q), n = app.pflege.abrufen(s);
        kursliste(res, s, Meldung("Neue Kurse", n.to!string));
    });
    r.post("/web/kurse/csv", (scope Anfrage q, scope Antwort res) {
        const s = symbol(q);
        auto datei = "csv" in q.files;
        if (datei is null) throw new Eingabefehler("Keine Datei ausgewählt");
        string text;
        try text = readText((*datei).tempPath.toString);
        catch (Exception e) throw new Eingabefehler("CSV muss in UTF-8 gespeichert sein");
        const n = app.pflege.importieren(s, ausCsv(text));
        kursliste(res, s, Meldung("Importierte Kurse", n.to!string));
    });
    r.post("/web/kurse/speichern", (scope Anfrage q, scope Antwort res) {
        const s = symbol(q);
        double wert;
        try wert = q.form.get("schluss", "").to!double;
        catch (Exception e) throw new Eingabefehler("Kurs ungültig");
        app.pflege.erfassen(s, q.form.get("datum", ""), wert);
        kursliste(res, s, Meldung("Gespeichert"));
    });
    r.post("/web/kurse/loeschen", (scope Anfrage q, scope Antwort res) {
        const s = symbol(q);
        app.pflege.loeschen(s, gueltigesDatum(q.form.get("datum", "")));
        kursliste(res, s, Meldung("Gelöscht"));
    });
    r.post("/web/kurse/merken", (scope Anfrage q, scope Antwort res) {
        const s = symbol(q);
        app.watchlist.merken(s);
        kursliste(res, s, Meldung("Gespeichert"));
    });
}
