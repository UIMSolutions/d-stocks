/// Angaben und Formatierung für die Diet-Vorlagen
module uim.myapp.presentation.web.seite;
import std.algorithm, std.array, std.format : format;
import std.math : isNaN;
import vibe.data.json, vibe.textfilter.urlencode;
import uim.myapp.application.dtos.benutzer, uim.myapp.application.dtos.kurse;

struct Seite {
    string titel, pfad;
    BenutzerInfo benutzer; /// ohne Namen im Desktop-Fenster
}

/// Ergebnis einer Aktion; Zusatz steht unübersetzt dahinter
struct Meldung { string text, zusatz; bool fehler; }

string zahl(double x) { return isNaN(x) ? "–" : format("%.2f", x); }
string prozent(double anteil) {
    if (isNaN(anteil)) return "–";
    return format("%s%.2f %%", anteil > 0 ? "▲ +" : anteil < 0 ? "▼ " : "", anteil * 100);
}
string farbe(double x) { return isNaN(x) ? "text-secondary" : x > 0 ? "text-green" : x < 0 ? "text-red" : ""; }
string analyseLink(string symbol) { return "/analyse?symbol=" ~ urlEncode(symbol); }
string werte(string[string] w) { return serializeToJson(w).toString; } /// für hx-vals

/// Spalte -1 = Symbol, sonst Index der Periode
struct Sortierung {
    int spalte = -1;
    bool ab;

    string link(int s) const {
        return format("/?spalte=%s&ab=%s", s, (s == spalte ? !ab : s >= 0) ? 1 : 0);
    }
    string pfeil(int s) const { return s != spalte ? "" : ab ? "↓" : "↑"; }
    string aria(int s) const { return s != spalte ? "none" : ab ? "descending" : "ascending"; }
}

Veraenderung[] sortiert(Veraenderung[] v, Sortierung s) {
    if (s.spalte < 0) v.sort!((a, b) => s.ab ? a.symbol > b.symbol : a.symbol < b.symbol);
    else v.sort!((a, b) {
        const x = a.werte[s.spalte], y = b.werte[s.spalte];
        if (isNaN(x) || isNaN(y)) return !isNaN(x) && isNaN(y); // ohne Wert immer unten
        return s.ab ? x > y : x < y;
    });
    return v;
}
