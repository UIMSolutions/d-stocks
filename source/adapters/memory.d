/// Speicher im Arbeitsspeicher und als JSON-Datei
module adapters.memory;
import std, vibe.data.json, domain.analyse, ports;

class MemorySpeicher : KursSpeicher {
    protected double[string][string] kurse; // Symbol -> Datum -> Schluss
    protected bool[string] liste;
    private const(Handel)[][string] trades;
    private const(Ergebnis)[][string] ergebnisse;
    private Berechnung[][string] berechnungen; // wird nicht in die Datei geschrieben, sondern beim Start berechnet

    protected void geaendert() {}

    void speichern(string s, const Kurs[] neu) {
        foreach (k; neu) kurse[s][k.datum] = k.schluss;
        geaendert();
    }
    Kurs[] laden(string s, string von, string bis) {
        auto p = s in kurse;
        if (p is null) return null;
        return (*p).keys.filter!(d => (!von.length || d >= von) && (!bis.length || d <= bis))
            .array.sort.map!(d => Kurs(d, (*p)[d])).array;
    }
    Kurs[] letzte(string s, size_t anzahl) {
        auto k = laden(s, "", "");
        return k[$ > anzahl ? $ - anzahl : 0 .. $];
    }
    void loeschen(string s, string datum) {
        if (auto p = s in kurse) {
            (*p).remove(datum);
            if (!(*p).length) kurse.remove(s);
            geaendert();
        }
    }
    void berechnungenErsetzen(string s, string ab, const Berechnung[] neu) {
        berechnungen[s] = berechnungen.get(s, null).filter!(b => b.datum < ab).array ~ neu.dup;
    }
    void simulationErsetzen(string s, const Handel[] h, const Ergebnis[] e) {
        trades[s] = h;
        ergebnisse[s] = e;
    }
    bool berechnungenVollstaendig(string s) {
        return berechnungen.get(s, null).length == (s in kurse ? kurse[s].length : 0);
    }
    string[] symbole() { return kurse.keys.sort.array; }
    void merken(string s) { liste[s] = true; geaendert(); }
    void vergessen(string s) { liste.remove(s); geaendert(); }
    string[] watchlist() { return liste.keys.sort.array; }
}

/// Schreibt nach jeder Änderung die ganze Datei (für kleine bis mittlere Bestände)
final class DateiSpeicher : MemorySpeicher {
    private string pfad;
    this(string pfad) {
        this.pfad = pfad;
        if (!pfad.exists) return;
        auto j = parseJsonString(readText(pfad));
        kurse = deserializeJson!(double[string][string])(j["kurse"]);
        liste = deserializeJson!(bool[string])(j["watchlist"]);
    }
    protected override void geaendert() {
        const tmp = pfad ~ ".tmp";
        std.file.write(tmp, Json(["kurse": serializeToJson(kurse), "watchlist": serializeToJson(liste)]).toString());
        rename(tmp, pfad); // ersetzt die alte Datei in einem Schritt
    }
}

unittest {
    auto m = new MemorySpeicher;
    m.speichern("A", [Kurs("2025-01-02", 2), Kurs("2025-01-01", 1)]);
    assert(m.laden("A", "", "")[0].schluss == 1);
    m.loeschen("A", "2025-01-01");
    assert(m.letzte("A", 2).length == 1);
}
