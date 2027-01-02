/// Anmeldung, eigenes Konto und Benutzerverwaltung (nur Servervariante)
module uim.myapp.presentation.web.benutzer;
import std.algorithm : canFind, startsWith;
import uim.foundation.core.enums : tryParseEnumName;
import vibe.http.router, vibe.http.server;
import uim.myapp.domain.enumerations.rolle, uim.myapp.domain.exceptions.fehler;
import uim.myapp.presentation.http.anwendung, uim.myapp.presentation.http.zugang, uim.myapp.presentation.web.seite;

/// Nur Ziele auf diesem Server, damit ein Link nicht auf fremde Seiten weiterleitet
string sicheresZiel(string z) {
    return z.startsWith("/") && !z.startsWith("//") && !z.canFind!(c => c == '\\' || c < ' ') ? z : "/";
}

/// Öffentlich: wird vor dem Zugangsschutz eingetragen
void registriereAnmeldung(URLRouter r, Anwendung app, Zugang zugang) {
    r.get("/anmelden", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        auto seite = Seite("Anmelden");
        const weiter = sicheresZiel(q.query.get("weiter", "/")), fehler = "", name = "";
        res.render!("anmelden.dt", seite, weiter, fehler, name);
    });
    r.post("/anmelden", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        pruefeHerkunft(q);
        const weiter = sicheresZiel(q.form.get("weiter", "/")), name = q.form.get("name", "");
        void ablehnen(string fehler, int code) {
            auto seite = Seite("Anmelden");
            res.statusCode = code;
            res.render!("anmelden.dt", seite, weiter, fehler, name);
        }
        try zugang.setzeToken(res, app.anmeldung.anmelden(name, q.form.get("kennwort", ""), q.clientAddress.toAddressString));
        catch (Anmeldefehler e) return ablehnen(e.msg, HTTPStatus.unauthorized);
        catch (ZuVieleVersuche e) return ablehnen(e.msg, HTTPStatus.tooManyRequests);
        res.redirect(weiter, HTTPStatus.seeOther);
    });
    r.post("/abmelden", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        pruefeHerkunft(q);
        app.anmeldung.abmelden(Zugang.token(q));
        zugang.loescheToken(res);
        res.redirect("/anmelden", HTTPStatus.seeOther);
    });
}

void registriereBenutzer(URLRouter r, Anwendung app, Zugang zugang) {
    r.get("/konto", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        auto seite = Seite("Konto", "/konto", q.angemeldet);
        const hatSchluessel = q.angemeldet.hatSchluessel, neuerSchluessel = "";
        res.render!("konto.dt", seite, hatSchluessel, neuerSchluessel);
    });
    r.post("/web/konto/kennwort", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        zugang.setzeToken(res, app.konto.kennwortAendern(q.angemeldet.name,
            q.form.get("bisher", ""), q.form.get("neu", ""), q.clientAddress.toAddressString));
        const meldung = Meldung("Gespeichert");
        res.render!("teile/meldung.dt", meldung);
    });
    r.post("/web/konto/schluessel", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        const neuerSchluessel = app.konto.schluesselErzeugen(q.angemeldet.name), hatSchluessel = true;
        const meldung = Meldung("Gespeichert");
        res.render!("teile/schluessel_antwort.dt", hatSchluessel, neuerSchluessel, meldung);
    });
    r.post("/web/konto/schluessel/loeschen", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        app.konto.schluesselLoeschen(q.angemeldet.name);
        const neuerSchluessel = "", hatSchluessel = false, meldung = Meldung("Gelöscht");
        res.render!("teile/schluessel_antwort.dt", hatSchluessel, neuerSchluessel, meldung);
    });

    r.get("/benutzer", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        nurAdmin(q);
        auto seite = Seite("Benutzer", "/benutzer", q.angemeldet);
        auto liste = app.verwaltung.alle();
        res.render!("benutzer.dt", seite, liste);
    });
    void aktion(string pfad, void delegate(string name, scope HTTPServerRequest q) tun) {
        r.post("/web/benutzer/" ~ pfad, (scope HTTPServerRequest q, scope HTTPServerResponse res) {
            nurAdmin(q);
            tun(q.form.get("name", ""), q);
            auto liste = app.verwaltung.alle();
            const meldung = Meldung("Gespeichert");
            res.render!("teile/benutzerliste_antwort.dt", liste, meldung);
        });
    }
    Rolle rolle(scope HTTPServerRequest q) {
        Rolle x;
        if (!tryParseEnumName(q.form.get("rolle", ""), x)) throw new Eingabefehler("Rolle ungültig");
        return x;
    }
    aktion("anlegen", (n, scope q) { app.verwaltung.anlegen(n, q.form.get("kennwort", ""), rolle(q)); });
    aktion("rolle", (n, scope q) { app.verwaltung.rolleSetzen(n, rolle(q)); });
    aktion("sperren", (n, scope q) { app.verwaltung.aktivSetzen(n, false); });
    aktion("entsperren", (n, scope q) { app.verwaltung.aktivSetzen(n, true); });
    aktion("kennwort", (n, scope q) { app.verwaltung.kennwortSetzen(n, q.form.get("kennwort", "")); });
    aktion("loeschen", (n, scope q) { app.verwaltung.loeschen(n); });
}
