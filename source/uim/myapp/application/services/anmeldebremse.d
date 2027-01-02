module uim.myapp.application.services.anmeldebremse;
import core.time : Duration, minutes;
import std.datetime.systime : SysTime;
import uim.foundation.core.clock : IClock;
import uim.myapp.domain.exceptions.fehler;

/// Begrenzt Fehlversuche je Schlüssel (Name und Herkunft)
final class Anmeldebremse {
    private enum hoechstens = 5;
    private enum Duration sperre = 5.minutes;
    private struct Zaehler { size_t versuche; SysTime bis; }
    private Zaehler[string] zaehler;
    private IClock uhr;
    this(IClock uhr) { this.uhr = uhr; }

    /// Vor der Prüfung aufrufen: Gleichzeitige Versuche zählen dadurch mit
    void versuch(string schluessel) {
        const jetzt = uhr.now();
        if (zaehler.length > 1000)
            foreach (k; zaehler.keys) if (zaehler[k].bis <= jetzt) zaehler.remove(k);
        auto z = zaehler.get(schluessel, Zaehler.init);
        if (z.bis <= jetzt) z = Zaehler.init;
        if (z.versuche >= hoechstens) throw new ZuVieleVersuche;
        zaehler[schluessel] = Zaehler(z.versuche + 1, jetzt + sperre);
    }
    void erfolg(string schluessel) { zaehler.remove(schluessel); }
}
