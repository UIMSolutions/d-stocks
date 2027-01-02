/// Zugangsschutz vor allen Seiten und Schnittstellen
module uim.myapp.presentation.http.zugang;
import core.time : hours;
import std.algorithm : findSplit, startsWith;
import std.base64 : Base64;
import std.uni : icmp;
import uim.foundation.core.option : Option;
import vibe.http.server, vibe.http.common, vibe.textfilter.urlencode;
import uim.myapp.application.dtos.benutzer, uim.myapp.ports.usecases.benutzer;

private enum keks = "sitzung";
private enum merkmal = "benutzer";

bool istSchnittstelle(string pfad) {
    return pfad.startsWith("/api/") || pfad.startsWith("/odata") || pfad.startsWith("/mcp");
}

/// Der angemeldete Benutzer; ohne Anmeldung (Desktop) ein leerer
BenutzerInfo angemeldet(scope HTTPServerRequest q) {
    if (auto b = merkmal in q.context) return b.get!BenutzerInfo;
    return BenutzerInfo.init;
}

void nurAdmin(scope HTTPServerRequest q) {
    enforceHTTP(q.angemeldet.istAdmin, HTTPStatus.forbidden, "Nur für Administratoren");
}

void sicherheitskopf(scope HTTPServerRequest q, scope HTTPServerResponse res) {
    res.headers["Content-Security-Policy"] = "default-src 'self'; style-src 'self' 'unsafe-inline'; "
        ~ "img-src 'self' data:; object-src 'none'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'";
    res.headers["X-Content-Type-Options"] = "nosniff";
    res.headers["Referrer-Policy"] = "same-origin";
    if (!q.requestPath.toString.startsWith("/static/")) res.headers["Cache-Control"] = "no-store";
}

/// Schutz vor Anfragen fremder Webseiten (CSRF)
void pruefeHerkunft(scope HTTPServerRequest q) {
    if (q.method == HTTPMethod.GET || q.method == HTTPMethod.HEAD) return;
    const seite = q.headers.get("Sec-Fetch-Site", ""), herkunft = q.headers.get("Origin", "");
    // Hinter einem Proxy kann Host abweichen, deshalb zählt zuerst die Angabe des Browsers
    const erlaubt = seite.length ? seite == "same-origin" || seite == "none"
        : !herkunft.length || herkunft.findSplit("://")[2] == q.host;
    enforceHTTP(erlaubt, HTTPStatus.forbidden, "Anfrage von einer fremden Seite abgelehnt");
}

final class Zugang {
    private Anmeldung anmeldung;
    private bool secure;
    private uint stunden;
    this(Anmeldung a, bool cookieSecure, uint sitzungStunden) {
        anmeldung = a; secure = cookieSecure; stunden = sitzungStunden;
    }

    void pruefen(scope HTTPServerRequest q, scope HTTPServerResponse res) {
        const pfad = q.requestPath.toString;
        if (anmeldung is null) { // Desktop: nur das eigene Fenster, auch bei umgebogenen DNS-Namen
            const host = q.host.findSplit(":")[0];
            enforceHTTP(host == "127.0.0.1" || host == "localhost", HTTPStatus.forbidden, "Nur lokal erreichbar");
            pruefeHerkunft(q);
            return;
        }
        Option!BenutzerInfo b;
        const schluessel = pfad.istSchnittstelle ? apiSchluessel(q) : "";
        if (schluessel.length) b = anmeldung.mitSchluessel(schluessel);
        else {
            b = anmeldung.mitToken(token(q));
            if (b.hasValue) pruefeHerkunft(q);
        }
        if (b.hasValue) {
            q.context[merkmal] = b.get;
            return;
        }
        if (pfad.istSchnittstelle) {
            // Basic nur für OData: Dort melden sich Excel und Power BI an
            res.headers["WWW-Authenticate"] = pfad.startsWith("/odata") ? `Basic realm="Kursauswertung"` : "Bearer";
            throw new HTTPStatusException(HTTPStatus.unauthorized, "Anmeldung erforderlich");
        }
        if ("HX-Request" in q.headers) {
            res.headers["HX-Redirect"] = "/anmelden";
            throw new HTTPStatusException(HTTPStatus.unauthorized, "Anmeldung erforderlich");
        }
        res.redirect(q.method == HTTPMethod.GET && pfad != "/" ? "/anmelden?weiter=" ~ urlEncode(q.requestURI)
            : "/anmelden", HTTPStatus.seeOther);
    }

    static string token(scope HTTPServerRequest q) { return q.cookies.get(keks, ""); }
    void setzeToken(scope HTTPServerResponse res, string token) {
        auto c = res.setCookie(keks, token);
        c.httpOnly = true;
        c.secure = secure;
        c.sameSite = Cookie.SameSite.lax;
        c.maxAge = stunden.hours;
    }
    void loescheToken(scope HTTPServerResponse res) {
        auto c = res.setCookie(keks, "geloescht");
        c.httpOnly = true;
        c.secure = secure;
        c.sameSite = Cookie.SameSite.lax;
        c.expires = "Thu, 01 Jan 1970 00:00:00 GMT";
    }

    /// Bearer-Schlüssel oder bei Basic das Kennwortfeld
    private static string apiSchluessel(scope HTTPServerRequest q) {
        auto t = q.headers.get("Authorization", "").findSplit(" ");
        if (icmp(t[0], "Bearer") == 0) return t[2];
        if (icmp(t[0], "Basic") != 0) return "";
        try return (cast(string) Base64.decode(t[2])).findSplit(":")[2];
        catch (Exception e) return "";
    }
}
