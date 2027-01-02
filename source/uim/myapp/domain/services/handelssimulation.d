/// Handelssimulation: kaufen am Tief, verkaufen am Hoch eines Zeitraums
module uim.myapp.domain.services.handelssimulation;
import uim.myapp.domain.types.berechnung, uim.myapp.domain.types.handel, uim.myapp.domain.types.kurs;

enum handelsVorlauf = 200; /// so viele Kurse müssen vor dem Signaltag vorliegen
enum kaufSchwelle = 0.0; /// Kauf bei norm <= Schwelle, also am Minimum des Zeitraums
enum verkaufSchwelle = 1.0; /// Verkauf bei norm >= Schwelle, also am Maximum

/// Je Zeitraum höchstens eine Position. Das Signal steht erst mit dem Schlusskurs fest,
/// gehandelt wird deshalb zum Schlusskurs des nächsten Handelstags.
Handel[] simulieren(const Kurs[] k, const Berechnung[] b) {
    Handel[] r;
    foreach (p, n; normPerioden) {
        Handel h;
        size_t kauf; // 0 = keine Position
        for (size_t i = handelsVorlauf; i + 1 < k.length; i++) {
            const x = b[i].norm[p]; // Vergleiche mit NaN sind falsch: kein Signal
            const naechster = k[i + 1];
            if (!kauf && x <= kaufSchwelle) {
                kauf = i + 1;
                h = Handel(n, naechster.datum, naechster.schluss);
            } else if (kauf && x >= verkaufSchwelle) {
                h.verkaufDatum = naechster.datum;
                h.verkaufKurs = naechster.schluss;
                h.gewinn = h.verkaufKurs - h.kaufKurs;
                h.prozent = (h.verkaufKurs / h.kaufKurs - 1) * 100;
                h.tage = i + 1 - kauf;
                r ~= h;
                kauf = 0;
            }
        }
        if (kauf) {
            h.tage = k.length - 1 - kauf;
            r ~= h;
        }
    }
    return r;
}

/// Eine Zeile je Zeitraum; leer, solange die Reihe für einen Handel zu kurz ist
Ergebnis[] summieren(const Kurs[] k, const Handel[] handel) {
    if (k.length < handelsVorlauf + 2) return null;
    Ergebnis[] r;
    const letzter = k[$ - 1].schluss;
    foreach (n; normPerioden) {
        auto e = Ergebnis(n);
        double faktor = 1;
        foreach (ref h; handel) {
            if (h.periode != n) continue;
            if (!h.verkaufDatum.length) {
                e.offenProzent = (letzter / h.kaufKurs - 1) * 100;
                continue;
            }
            e.trades++;
            if (h.gewinn > 0) e.gewinner++;
            else if (h.gewinn < 0) e.verlierer++;
            e.gewinn += h.gewinn;
            e.summeProzent += h.prozent;
            faktor *= h.verkaufKurs / h.kaufKurs;
        }
        e.gesamtProzent = (faktor - 1) * 100;
        e.haltenProzent = (letzter / k[handelsVorlauf + 1].schluss - 1) * 100;
        r ~= e;
    }
    return r;
}

