/// Liest hochgeladene CSV-Dateien (deutsch mit Semikolon oder englisch mit Komma)
module uim.myapp.presentation.http.csv;
import std.algorithm, std.array, std.conv : to;
import std.format : format;
import std.math : isFinite;
import std.string : splitLines, strip, toLower;
import uim.myapp.domain.exceptions.fehler, uim.myapp.domain.types.kurs;

Kurs[] ausCsv(string text) {
    auto zeilen = text.replace("\ufeff", "").replace("\"", "").splitLines.filter!(z => z.strip.length).array;
    if (zeilen.length < 2) throw new Eingabefehler("CSV enthält keine Daten");
    const trenner = zeilen[0].canFind(';') ? ";" : ",";
    auto kopf = zeilen[0].split(trenner).map!(s => s.strip.toLower).array;
    const d = kopf.countUntil!(s => s == "date" || s == "datum");
    const c = kopf.countUntil!(s => s == "close" || s == "schluss" || s == "schlusskurs");
    if (d < 0 || c < 0) throw new Eingabefehler("Spalten Datum/Date und Schluss/Close fehlen");
    Kurs[] r;
    foreach (z; zeilen[1 .. $]) {
        auto f = z.split(trenner);
        if (f.length <= max(d, c)) continue;
        string datum = f[d].strip, wert = f[c].strip;
        if (wert.empty || wert == "null") continue;
        auto t = datum.split(".");
        if (t.length == 3) datum = format("%s-%02s-%02s", t[2], t[1], t[0]).replace(" ", "0");
        datum = gueltigesDatum(datum);
        if (trenner == ";" && wert.canFind(',')) wert = wert.replace(".", "").replace(",", ".");
        double preis;
        try preis = wert.to!double;
        catch (Exception e) preis = 0;
        if (!isFinite(preis) || preis <= 0) throw new Eingabefehler("Ungültiger Kurs am " ~ datum);
        r ~= Kurs(datum, preis);
    }
    return r;
}
