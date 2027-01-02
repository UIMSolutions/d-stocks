module uim.myapp.application.usecases.kurse_pflegen;
import std.algorithm, std.array, std.math : isClose, isFinite;
import uim.myapp.application.dtos.kurse, uim.myapp.domain.exceptions.fehler;
import uim.myapp.domain.services.berechnungen, uim.myapp.domain.services.handelssimulation, uim.myapp.domain.types.kurs;
import uim.myapp.ports.gateways.kurs_quelle, uim.myapp.ports.repositories.kurs_repository, uim.myapp.ports.usecases.kurse;

private enum historieAb = "2000-01-01";

final class KursePflegen : KursPflege {
    private KursRepository speicher;
    private KursQuelle quelle;
    this(KursRepository s, KursQuelle q) { speicher = s; quelle = q; }

    size_t erfassen(string s, string datum, double schluss) {
        datum = gueltigesDatum(datum);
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
        foreach (s; (indexSymbole.dup ~ speicher.watchlist()).sort.uniq) {
            try r ~= Abruf(s, abrufen(s));
            catch (Exception e) r ~= Abruf(s, 0, e.msg.length ? e.msg : "Unbekannter Fehler");
        }
        return r;
    }
}
