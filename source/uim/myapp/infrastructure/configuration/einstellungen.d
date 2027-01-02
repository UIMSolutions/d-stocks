/// Einstellungen: Vorgaben im Code, darüber config/default.json, darüber Umgebungsvariablen
module uim.myapp.infrastructure.configuration.einstellungen;
import std.ascii : isUpper, toUpper;
import std.conv : to;
import std.exception : enforce;
import std.file : exists, readText;
import std.process : environment;
import vibe.data.json;

struct Einstellungen {
    ushort port = 8080;
    string bind = "127.0.0.1";
    string speicher = "sqlite"; /// sqlite, datei oder memory
    string db; /// leer = kurse.db oder kurse.json
    string benutzerDb = "benutzer.json"; /// nur bei speicher = datei
    string tlsCert, tlsKey;
    bool cookieSecure; /// hinter einem HTTPS-Proxy einschalten; mit eigenem TLS immer aktiv
    uint sitzungStunden = 12;
    string adminName = "admin"; /// nur für den ersten Start
    string adminKennwort; /// leer = wird erzeugt und einmal ausgegeben

    bool tls() const { return tlsCert.length && tlsKey.length; }
    string datenbank() const { return db.length ? db : speicher == "datei" ? "kurse.json" : "kurse.db"; }
}

/// sitzungStunden -> SITZUNG_STUNDEN
private string umgebungsname(string feld) {
    string r;
    foreach (c; feld) {
        if (c.isUpper) r ~= '_';
        r ~= c.toUpper;
    }
    return r;
}

Einstellungen ladeEinstellungen(string pfad = environment.get("CONFIG", "config/default.json")) {
    Einstellungen e;
    auto j = pfad.exists ? parseJsonString(readText(pfad)) : Json.emptyObject;
    static foreach (i, name; __traits(allMembers, Einstellungen)) {{
        static if (is(typeof(e.tupleof[i]) T)) {
            if (name in j) e.tupleof[i] = j[name].to!T;
            const wert = environment.get(umgebungsname(name), "");
            if (wert.length) {
                try e.tupleof[i] = wert.to!T;
                catch (Exception x) throw new Exception(umgebungsname(name) ~ " ist ungültig: " ~ wert);
            }
        }
    }}
    enforce(e.sitzungStunden > 0, "SITZUNG_STUNDEN muss größer 0 sein");
    enforce(!e.tlsCert.length == !e.tlsKey.length, "TLS_CERT und TLS_KEY gehören zusammen");
    return e;
}
