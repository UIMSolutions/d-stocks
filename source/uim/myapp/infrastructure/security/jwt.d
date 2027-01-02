/// Sitzungs-Token als JWT (HS256)
module uim.myapp.infrastructure.security.jwt;
import core.time : Duration;
import std.array : split;
import std.base64 : Base64URLNoPadding;
import std.digest : secureEqual;
import std.digest.hmac : hmac;
import std.digest.sha : SHA256;
import std.string : representation;
import uim.foundation.core.clock : IClock;
import uim.foundation.core.option : Option;
import vibe.data.json;
import uim.myapp.infrastructure.security.krypto : zufallsBytes;
import uim.myapp.ports.services.sicherheit;

/// Der Schlüssel gilt nur für diesen Prozess: Ein Neustart beendet alle Sitzungen,
/// dafür liegt kein Signaturgeheimnis auf der Platte.
final class JwtDienst : TokenDienst {
    private enum kopf = Base64URLNoPadding.encode(`{"alg":"HS256","typ":"JWT"}`.representation).idup;
    private const(ubyte)[] geheim;
    private IClock uhr;
    private Duration dauer;
    private long[string] gesperrt; // Signatur -> Ablauf

    this(IClock uhr, Duration dauer) {
        this.uhr = uhr; this.dauer = dauer;
        geheim = zufallsBytes(32);
    }

    string ausstellen(Sitzungsangabe s) {
        import std.digest : toHexString;
        const jetzt = uhr.now().toUnixTime;
        const inhalt = Json(["sub": Json(s.name), "sid": Json(s.sitzung), "iat": Json(jetzt),
            "exp": Json(jetzt + dauer.total!"seconds"), "jti": Json(zufallsBytes(8).toHexString)]).toString;
        const daten = kopf ~ "." ~ Base64URLNoPadding.encode(inhalt.representation).idup;
        return daten ~ "." ~ signatur(daten);
    }
    Option!Sitzungsangabe pruefen(string token) {
        const j = lies(token);
        if (j.type != Json.Type.object || token.split(".")[2] in gesperrt) return typeof(return).none;
        return typeof(return).some(Sitzungsangabe(j["sub"].get!string, j["sid"].get!string));
    }
    void sperren(string token) {
        const jetzt = uhr.now().toUnixTime;
        foreach (k; gesperrt.keys) if (gesperrt[k] <= jetzt) gesperrt.remove(k);
        const j = lies(token);
        if (j.type == Json.Type.object) gesperrt[token.split(".")[2]] = j["exp"].get!long;
    }

    /// Inhalt eines echten, nicht abgelaufenen Tokens, sonst undefined
    private Json lies(string token) {
        auto t = token.split(".");
        // Der Kopf muss genau unserer sein; ein anderes Verfahren ist damit ausgeschlossen
        if (t.length != 3 || t[0] != kopf || !secureEqual(signatur(t[0] ~ "." ~ t[1]), t[2])) return Json.undefined;
        auto j = parseJsonString((cast(string) Base64URLNoPadding.decode(t[1])));
        return j["exp"].get!long > uhr.now().toUnixTime ? j : Json.undefined;
    }
    private string signatur(string daten) {
        auto h = hmac!SHA256(geheim);
        h.put(daten.representation);
        const summe = h.finish();
        return Base64URLNoPadding.encode(summe[]).idup;
    }
}
