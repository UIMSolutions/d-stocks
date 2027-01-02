module uim.myapp.application.tests.kurse_test;
version (unittest):
import std;
import uim.myapp.application.usecases.kurse_auswerten, uim.myapp.application.usecases.kurse_pflegen;
import uim.myapp.application.usecases.watchlist_pflegen, uim.myapp.domain.exceptions.fehler, uim.myapp.domain.services.berechnungen;
import uim.myapp.domain.types.berechnung, uim.myapp.domain.types.kurs, uim.myapp.persistence.repositories.memory_kurse;
import uim.myapp.ports.gateways.kurs_quelle;

private enum historieAb = "2000-01-01";
private final class TestQuelle : KursQuelle {
    Kurs[] daten;
    string[] anfragen;
    Kurs[] holen(string symbol, string von) {
        enforce(symbol != "KAPUTT", "nicht gefunden");
        anfragen ~= von;
        return daten.filter!(k => k.datum >= von).array;
    }
}

unittest {
    auto q = new TestQuelle;
    auto sp = new MemoryKurse;
    auto d = new KursePflegen(sp, q);
    auto w = new WatchlistPflegen(sp);
    const start = Date(2025, 1, 1);
    foreach (i; 0 .. 250) q.daten ~= Kurs((start + i.days).toISOExtString, 100 + i);
    assert(d.abrufen("A") == 250 && q.anfragen == [historieAb]);

    // Nur Neues laden; der vorläufige letzte Kurs wird korrigiert
    q.anfragen = null;
    q.daten[$ - 1].schluss = 350;
    foreach (i; 250 .. 253) q.daten ~= Kurs((start + i.days).toISOExtString, 100 + i);
    assert(d.abrufen("A") == 3);
    assert(q.anfragen == [q.daten[240].datum]);
    assert(sp.laden("A", "", "") == q.daten);

    // Bereinigung nach Dividende: ganze Reihe ersetzen
    q.anfragen = null;
    foreach (ref k; q.daten) k.schluss *= 0.98;
    assert(d.abrufen("A") == 0 && q.anfragen.length == 2);
    assert(sp.laden("A", "", "") == q.daten);

    // Liste: alles oder nichts, Fehler einzelner Symbole blockieren nicht
    assertThrown!Eingabefehler(w.aufnehmen("A, B/C"));
    assert(!sp.watchlist().length);
    w.aufnehmen("a; kaputt\nneu");
    assert(sp.watchlist() == ["A", "KAPUTT", "NEU"]);
    auto r = d.alleAbrufen();
    assert(r.filter!(x => x.fehler.length).map!(x => x.symbol).equal(["KAPUTT"]));
    auto u = new KurseAuswerten(sp).veraenderungen();
    assert(u[0].werte.length == 6 && isClose(u[0].werte[0], 352.0 / 347 - 1));
    assert(isNaN(u[1].werte[0]));
}

unittest {
    static class Pruef : MemoryKurse {
        Berechnung[] stand;
        override void berechnungenErsetzen(string s, string ab, const Berechnung[] neu) {
            super.berechnungenErsetzen(s, ab, neu);
            stand = stand.filter!(b => b.datum < ab).array ~ neu.dup;
        }
    }
    auto sp = new Pruef;
    auto d = new KursePflegen(sp, new TestQuelle);
    void pruefe() {
        auto soll = berechnen(sp.laden("A", "", ""));
        assert(sp.stand.map!(b => b.to!string).equal(soll.map!(b => b.to!string)));
        assert(sp.berechnungenVollstaendig("A"));
    }
    foreach (i; 1 .. 9) d.erfassen("A", format("2025-01-%02d", i), 100 + i * i);
    pruefe();
    d.erfassen("A", "2025-01-03", 50); // rückwirkend geändert
    pruefe();
    d.loeschen("A", "2025-01-05");
    pruefe();
    sp.speichern("A", [Kurs("2025-01-20", 70)]); // Bestand ohne Berechnung
    assert(!sp.berechnungenVollstaendig("A"));
    d.berechnungenErgaenzen();
    pruefe();
}
