/// Kursquellen: CSV-Datei und Yahoo Finance
module adapters.quellen;
import std, domain.analyse;
static import ports;
import vibe.data.json, vibe.http.client, vibe.textfilter.urlencode;

Kurs[] ausCsv(string text) {
    auto zeilen = text.replace("\ufeff", "").replace("\"", "").splitLines.filter!(z => z.strip.length).array;
    enforce(zeilen.length > 1, "CSV enthält keine Daten");
    const trenner = zeilen[0].canFind(';') ? ";" : ",";
    auto kopf = zeilen[0].split(trenner).map!(s => s.strip.toLower).array;
    const d = kopf.countUntil!(s => s == "date" || s == "datum");
    const c = kopf.countUntil!(s => s == "close" || s == "schluss" || s == "schlusskurs");
    enforce(d >= 0 && c >= 0, "Spalten Datum/Date und Schluss/Close fehlen");
    Kurs[] r;
    foreach (z; zeilen[1 .. $]) {
        auto f = z.split(trenner);
        if (f.length <= max(d, c)) continue;
        string datum = f[d].strip, wert = f[c].strip;
        if (wert.empty || wert == "null") continue;
        auto t = datum.split(".");
        if (t.length == 3) datum = format("%s-%02d-%02d", t[2], t[1].to!int, t[0].to!int);
        datum = Date.fromISOExtString(datum).toISOExtString; // prüft das Datum
        if (trenner == ";" && wert.canFind(',')) wert = wert.replace(".", "").replace(",", ".");
        const preis = wert.to!double;
        enforce(preis > 0, "Ungültiger Kurs am " ~ datum);
        r ~= Kurs(datum, preis);
    }
    return r;
}

Kurs[] vonYahoo(string symbol, string von) {
    Kurs[] r;
    const ab = SysTime(Date.fromISOExtString(von), UTC()).toUnixTime;
    requestHTTP("https://query1.finance.yahoo.com/v8/finance/chart/" ~ urlEncode(symbol) ~
        "?period1=" ~ ab.to!string ~ "&period2=" ~ Clock.currTime.toUnixTime.to!string ~ "&interval=1d",
        (scope req) { req.headers["User-Agent"] = "Mozilla/5.0"; },
        (scope res) {
            enforce(res.statusCode == 200, "Yahoo antwortet mit Status " ~ res.statusCode.to!string);
            auto e = res.readJson()["chart"]["result"][0];
            auto zeit = e["timestamp"];
            auto werte = e["indicators"]["adjclose"][0]["adjclose"]; // splitt-/dividendenbereinigt
            foreach (i; 0 .. zeit.length) {
                if (werte[i].type == Json.Type.null_) continue;
                auto tag = SysTime.fromUnixTime(zeit[i].get!long, UTC()).toISOExtString[0 .. 10];
                r ~= Kurs(tag, werte[i].to!double);
            }
        });
    return r;
}

final class Yahoo : ports.KursQuelle {
    Kurs[] holen(string symbol, string von) { return vonYahoo(symbol, von); }
}
