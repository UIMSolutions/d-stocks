module uim.myapp.application.usecases.kurse_auswerten;
import std.algorithm, std.array;
import uim.myapp.application.dtos.kurse, uim.myapp.domain.exceptions.fehler, uim.myapp.domain.types.kurs;
import kennzahlen = uim.myapp.domain.services.kennzahlen;
import uim.myapp.ports.repositories.kurs_repository, uim.myapp.ports.usecases.kurse;

final class KurseAuswerten : KursAuswertung {
    private KursRepository speicher;
    this(KursRepository s) { speicher = s; }

    string[] symbole() { return speicher.symbole(); }
    Kurs[] kurse(string s, string von, string bis) { return speicher.laden(s, von, bis); }
    Kurs[] letzte(string s, size_t anzahl) { return speicher.letzte(s, anzahl); }
    Kurs einzeln(string s, string datum) {
        auto k = speicher.laden(s, datum, datum);
        if (!k.length) throw new NichtGefunden("Kein Kurs an diesem Datum");
        return k[0];
    }
    Analyse analyse(string s, string von, string bis, size_t f) {
        if (f < 2 || f > 2000) throw new Eingabefehler("Fenster: 2 bis 2000 Handelstage");
        auto k = speicher.laden(s, von, bis);
        if (k.length < 2) throw new NichtGefunden("Zu wenige Kurse im Zeitraum");
        with (kennzahlen)
            return Analyse(auswerten(k), k, sma(k, f), gleitExtrem(k, f, true), gleitExtrem(k, f, false),
                gleitVola(k, f), normiert(k), sma(k, 50), sma(k, 200));
    }
    Stand[] indizes() { return indexSymbole.map!(s => stand(s)).array; }
    Stand[] watchlist() { return speicher.watchlist().map!(s => stand(s)).array; }
    Veraenderung[] veraenderungen() {
        Veraenderung[] r;
        foreach (s; speicher.watchlist()) {
            auto k = speicher.letzte(s, perioden[$ - 1] + 1);
            auto werte = kennzahlen.veraenderungen(k, perioden);
            r ~= k.length ? Veraenderung(s, k[$ - 1].datum, k[$ - 1].schluss, werte)
                : Veraenderung(s, "", double.nan, werte);
        }
        return r;
    }
    private Stand stand(string s) {
        auto k = speicher.letzte(s, 2);
        if (k.length < 2) return Stand(s);
        return Stand(s, k[1].schluss, k[1].schluss / k[0].schluss - 1, k[1].datum);
    }
}
