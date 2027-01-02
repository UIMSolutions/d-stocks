/// Composition Root: verbindet Adapter mit dem Kern
module app;
import core.time : hours;
import vibe.core.core;
import uim.foundation.core.clock : SystemClock;
import uim.myapp.application.services.anmeldebremse;
import uim.myapp.application.usecases.anmelden, uim.myapp.application.usecases.benutzer_verwalten;
import uim.myapp.application.usecases.kurse_auswerten, uim.myapp.application.usecases.kurse_pflegen;
import uim.myapp.application.usecases.watchlist_pflegen;
import uim.myapp.infrastructure.clients.yahoo, uim.myapp.infrastructure.configuration.einstellungen;
import uim.myapp.infrastructure.security.jwt, uim.myapp.infrastructure.security.krypto, uim.myapp.infrastructure.workers.tagesabruf;
import uim.myapp.persistence.repositories.memory_benutzer, uim.myapp.persistence.repositories.memory_kurse;
import uim.myapp.persistence.repositories.sqlite_benutzer, uim.myapp.persistence.repositories.sqlite_kurse;
import uim.myapp.persistence.storages.sqlite;
import uim.myapp.ports.repositories.benutzer_repository, uim.myapp.ports.repositories.kurs_repository;
import uim.myapp.presentation.http.anwendung, uim.myapp.presentation.http.server, uim.myapp.presentation.http.zugang;

private struct Speicher { KursRepository kurse; BenutzerRepository benutzer; }

private Speicher waehleSpeicher(const Einstellungen e) {
    switch (e.speicher) {
        case "memory": return Speicher(new MemoryKurse, new MemoryBenutzer);
        case "datei": return Speicher(new DateiKurse(e.datenbank), new DateiBenutzer(e.benutzerDb));
        case "sqlite":
            auto db = oeffneSqlite(e.datenbank);
            return Speicher(new SqliteKurse(db), new SqliteBenutzer(db));
        default: throw new Exception("SPEICHER muss memory, datei oder sqlite sein");
    }
}

private Anwendung baueAnwendung(const Einstellungen e, bool mitAnmeldung) {
    auto speicher = waehleSpeicher(e);
    Anwendung app;
    app.pflege = new KursePflegen(speicher.kurse, new Yahoo);
    app.auswertung = new KurseAuswerten(speicher.kurse);
    app.watchlist = new WatchlistPflegen(speicher.kurse);
    if (mitAnmeldung) {
        auto uhr = new SystemClock;
        auto hasher = new ScryptHasher;
        auto geheimnisse = new OpensslGeheimnisse;
        auto anmelden = new Anmelden(speicher.benutzer, hasher, geheimnisse,
            new JwtDienst(uhr, e.sitzungStunden.hours), new Anmeldebremse(uhr));
        app.anmeldung = anmelden;
        app.konto = anmelden;
        app.verwaltung = new BenutzerVerwalten(speicher.benutzer, hasher, geheimnisse, uhr);
    }
    return app;
}

private void starte(Einstellungen e, Anwendung app) {
    app.pflege.berechnungenErgaenzen();
    lausche(e, baueRouter(app, new Zugang(app.anmeldung, e.tls || e.cookieSecure, e.sitzungStunden)));
    starteTagesabruf(app.pflege);
}

version (unittest) {} else version (Desktop) {
    import core.sync.semaphore, core.thread;
    import vibe.core.sync : createSharedManualEvent;
    import std.conv : to;
    import std.exception : enforce;
    import uim.myapp.presentation.webview.fenster;

    void main() {
        auto e = ladeEinstellungen();
        // Ohne Anmeldung darf die Desktop-Variante nie im Netz stehen
        e.bind = "127.0.0.1";
        e.tlsCert = e.tlsKey = null;
        string fehler;
        auto bereit = new Semaphore(0);
        auto ende = createSharedManualEvent();
        // Das Fenster braucht den Hauptthread, vibe.d läuft daneben
        auto server = new Thread({
            try starte(e, baueAnwendung(e, false));
            catch (Exception x) fehler = x.msg.length ? x.msg : "Unbekannter Fehler";
            bereit.notify();
            if (fehler.length) return;
            // Die Schleife muss ihr eigener Thread beenden, von außen bliebe der Prozess hängen
            runTask(() nothrow { ende.waitUninterruptible(0); exitEventLoop(); });
            runEventLoop();
        });
        server.start();
        bereit.wait();
        enforce(!fehler.length, fehler);
        scope (exit) { ende.emit(); server.join(); }
        zeigeFenster("Kursauswertung", "http://127.0.0.1:" ~ e.port.to!string);
    }
} else {
    import std.stdio : stderr;
    import uim.myapp.presentation.cli.kennwort;

    /// Führt eine Aufgabe in einem Task aus, bevor der Server läuft (das Hashen wartet auf Arbeitsthreads)
    private void imTask(void delegate() aufgabe) {
        Exception fehler;
        runTask(() nothrow {
            try aufgabe();
            catch (Exception e) fehler = e;
            exitEventLoop();
        });
        runEventLoop();
        if (fehler !is null) throw fehler;
    }

    int main(string[] args) {
        const e = ladeEinstellungen();
        Anwendung app;
        if (args.length > 1 && args[1] == "kennwort") {
            if (args.length != 3) { stderr.writeln("Aufruf: ", args[0], " kennwort NAME"); return 2; }
            int ergebnis;
            imTask({ ergebnis = setzeKennwort(baueAnwendung(e, true).verwaltung, args[2]); });
            return ergebnis;
        }
        imTask({
            app = baueAnwendung(e, true);
            const kennwort = app.verwaltung.ersterStart(e.adminName, e.adminKennwort);
            if (kennwort.length)
                stderr.writefln("Erster Start: Benutzer %s, Kennwort %s (wird nur einmal angezeigt)", e.adminName, kennwort);
        });
        starte(e, app);
        return runApplication();
    }
}
