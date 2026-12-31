/// Anwendungsfälle; kennt nur Domäne und Ports
module application.dienst;
import std, domain.analyse, ports;

class Eingabefehler : Exception { this(string m) { super(m); } }
class NichtGefunden : Exception { this(string m) { super(m); } }

immutable indizes = ["^GDAXI", "^STOXX50E", "^GSPC", "^IXIC"];

immutable size_t[] perioden = [5, 10, 20, 50, 100, 200]; // Handelstage
private enum historieAb = "2000-01-01";

struct Veraenderung { string symbol, datum; double kurs; double[] werte; }
struct Abruf { string symbol; size_t neu; string fehler; }

struct Stand { string symbol; double kurs = 0, aenderung = 0; string datum; }

struct Analyse {
    Kennzahlen kennzahlen;
    Kurs[] kurse;
    double[] mittel, max, min, vola, normiert, sma50, sma200;
}

final class Dienst {
    KursSpeicher speicher;
    private KursQuelle quelle;
    this(KursSpeicher s, KursQuelle q) { speicher = s; quelle = q; }

    static string symbol(string roh) {
        auto s = roh.toUpper;
        if (s.matchFirst(regex(`^[A-Z0-9.^=-]{1,20}$`)).empty) throw new Eingabefehler("Ungültiges Symbol: " ~ roh);
        return s;
    }
    size_t erfassen(string s, string datum, double schluss) {
        try datum = Date.fromISOExtString(datum).toISOExtString;
        catch (Exception e) throw new Eingabefehler("Datum ungültig");
        if (!isFinite(schluss) || schluss <= 0) throw new Eingabefehler("Kurs muss größer 0 sein");
        return importieren(s, [Kurs(datum, schluss)]);
    }
    size_t importieren(string s, Kurs[] k) {
        if (!k.length) throw new Eingabefehler("Keine Kurse gefunden");
        aendern(s, k.map!(x => x.datum).minElement, { speicher.speichern(s, k); });
        return k.length;
    }
    void loeschen(string s, string datum) {
        aendern(s, datum, { speicher.loeschen(s, datum); });
    }
    /// Ändert Kurse ab einem Datum und rechnet von dort an neu; frühere Tage hängen nicht davon ab.
    /// Veraltete Berechnungen verschwinden zuerst: Nach einem Abbruch fehlen sie und werden beim
    /// nächsten Start ergänzt, statt unbemerkt falsch zu bleiben.
    private void aendern(string s, string ab, scope void delegate() schreiben) {
        speicher.berechnungenErsetzen(s, ab, null);
        scope (exit) neuBerechnen(s, ab);
        schreiben();
    }
    private void neuBerechnen(string s, string ab) {
        auto k = speicher.laden(s, "", "");
        auto b = berechnen(k);
        // Zuerst die Simulation: Vollständige Berechnungen bedeuten dann, dass auch sie aktuell ist
        auto handel = simulieren(k, b);
        speicher.simulationErsetzen(s, handel, summieren(k, handel));
        speicher.berechnungenErsetzen(s, ab, b.find!(x => x.datum >= ab));
    }
    /// Für Bestände, zu denen Berechnungen fehlen
    void berechnungenErgaenzen() {
        foreach (s; speicher.symbole())
            if (!speicher.berechnungenVollstaendig(s)) neuBerechnen(s, "");
    }
    /// Ergänzt fehlende neuere Kurse und liefert die Anzahl neuer Tage.
    /// Die jüngsten Tage werden überlappend geladen: Der letzte Kurs kann untertägig gespeichert
    /// worden sein, und nach Dividenden oder Splitts ändert die Quelle die ganze bereinigte Reihe.
    /// Weicht die Überlappung ab, wird deshalb die gesamte Historie ersetzt.
    size_t abrufen(string s) {
        enum ueberlappung = 10;
        auto alt = speicher.letzte(s, perioden[$ - 1] + 1);
        Kurs[] neu;
        if (alt.length > perioden[$ - 1]) { // kurze Reihen immer vollständig laden
            alt = alt[$ - ueberlappung .. $];
            neu = quelle.holen(s, alt[0].datum);
            if (!passtZusammen(alt[0 .. $ - 1], neu)) neu = null;
        }
        if (!neu.length) neu = quelle.holen(s, historieAb);
        const bisher = alt.length ? alt[$ - 1].datum : "";
        importieren(s, neu);
        return neu.count!(k => k.datum > bisher);
    }
    private static bool passtZusammen(const Kurs[] alt, const Kurs[] neu) {
        double[string] n;
        foreach (k; neu) n[k.datum] = k.schluss;
        auto gemeinsam = alt.filter!(k => k.datum in n);
        return !gemeinsam.empty && gemeinsam.all!(k => isClose(k.schluss, n[k.datum], 1e-5));
    }
    /// Aktualisiert Indizes und Liste; ein Fehler bei einem Symbol hält die übrigen nicht auf
    Abruf[] alleAbrufen() {
        Abruf[] r;
        foreach (s; beobachtet()) {
            try r ~= Abruf(s, abrufen(s));
            catch (Exception e) r ~= Abruf(s, 0, e.msg.length ? e.msg : "Unbekannter Fehler");
        }
        return r;
    }
    /// Nimmt Symbole auf, getrennt durch Leerraum, Komma oder Semikolon; bei einem Fehler keines
    string[] listeMerken(string text) {
        auto neu = text.splitter(regex(`[\s,;]+`)).filter!(x => x.length).map!(x => symbol(x)).array;
        if (!neu.length) throw new Eingabefehler("Keine Symbole angegeben");
        foreach (s; neu) speicher.merken(s);
        return neu;
    }
    Veraenderung[] uebersicht() {
        Veraenderung[] r;
        foreach (s; speicher.watchlist()) {
            auto k = speicher.letzte(s, perioden[$ - 1] + 1);
            r ~= k.length ? Veraenderung(s, k[$ - 1].datum, k[$ - 1].schluss, veraenderungen(k, perioden))
                : Veraenderung(s, "", double.nan, veraenderungen(k, perioden));
        }
        return r;
    }
    Kurs einzeln(string s, string datum) {
        auto k = speicher.laden(s, datum, datum);
        if (!k.length) throw new NichtGefunden("Kein Kurs an diesem Datum");
        return k[0];
    }
    Analyse analyse(string s, string von, string bis, size_t f) {
        if (f < 2 || f > 2000) throw new Eingabefehler("Fenster: 2 bis 2000 Handelstage");
        auto k = speicher.laden(s, von, bis);
        if (k.length < 2) throw new NichtGefunden("Zu wenige Kurse im Zeitraum");
        return Analyse(auswerten(k), k, sma(k, f), gleitExtrem(k, f, true), gleitExtrem(k, f, false),
            gleitVola(k, f), normiert(k), sma(k, 50), sma(k, 200));
    }
    Stand stand(string s) {
        auto k = speicher.letzte(s, 2);
        if (k.length < 2) return Stand(s);
        return Stand(s, k[1].schluss, k[1].schluss / k[0].schluss - 1, k[1].datum);
    }
    string[] beobachtet() { return (indizes.dup ~ speicher.watchlist()).sort.uniq.array; }
}

version (unittest) {
    import adapters.memory;
    private final class TestQuelle : KursQuelle {
        Kurs[] daten;
        string[] anfragen;
        Kurs[] holen(string symbol, string von) {
            enforce(symbol != "KAPUTT", "nicht gefunden");
            anfragen ~= von;
            return daten.filter!(k => k.datum >= von).array;
        }
    }
}

unittest {
    auto q = new TestQuelle;
    auto d = new Dienst(new MemorySpeicher, q);
    const start = Date(2025, 1, 1);
    foreach (i; 0 .. 250) q.daten ~= Kurs((start + i.days).toISOExtString, 100 + i);
    assert(d.abrufen("A") == 250 && q.anfragen == [historieAb]);

    // Nur Neues laden; der vorläufige letzte Kurs wird korrigiert
    q.anfragen = null;
    q.daten[$ - 1].schluss = 350;
    foreach (i; 250 .. 253) q.daten ~= Kurs((start + i.days).toISOExtString, 100 + i);
    assert(d.abrufen("A") == 3);
    assert(q.anfragen == [q.daten[240].datum]);
    assert(d.speicher.laden("A", "", "") == q.daten);

    // Bereinigung nach Dividende: ganze Reihe ersetzen
    q.anfragen = null;
    foreach (ref k; q.daten) k.schluss *= 0.98;
    assert(d.abrufen("A") == 0 && q.anfragen.length == 2);
    assert(d.speicher.laden("A", "", "") == q.daten);

    // Liste: alles oder nichts, Fehler einzelner Symbole blockieren nicht
    assertThrown!Eingabefehler(d.listeMerken("A, B/C"));
    assert(!d.speicher.watchlist().length);
    d.listeMerken("a; kaputt\nneu");
    assert(d.speicher.watchlist() == ["A", "KAPUTT", "NEU"]);
    auto r = d.alleAbrufen();
    assert(r.filter!(x => x.fehler.length).map!(x => x.symbol).equal(["KAPUTT"]));
    auto u = d.uebersicht();
    assert(u[0].werte.length == 6 && isClose(u[0].werte[0], 352.0 / 347 - 1));
    assert(isNaN(u[1].werte[0]));
}

unittest {
    static class Pruef : MemorySpeicher {
        Berechnung[] stand;
        override void berechnungenErsetzen(string s, string ab, const Berechnung[] neu) {
            super.berechnungenErsetzen(s, ab, neu);
            stand = stand.filter!(b => b.datum < ab).array ~ neu.dup;
        }
    }
    auto sp = new Pruef;
    auto d = new Dienst(sp, new TestQuelle);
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
