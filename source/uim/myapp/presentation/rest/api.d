/// REST-Schnittstelle unter /api
module uim.myapp.presentation.rest.api;
import std.algorithm, std.array, std.conv : to;
import std.math : isNaN;
import vibe.data.json, vibe.http.router, vibe.http.server, vibe.stream.operations : readAllUTF8;
import uim.myapp.application.dtos.kurse, uim.myapp.domain.exceptions.fehler, uim.myapp.domain.types.kurs;
import uim.myapp.presentation.http.anwendung, uim.myapp.presentation.http.csv;

private Json reihe(double[] w) {
    auto a = Json.emptyArray;
    foreach (x; w) a ~= isNaN(x) ? Json(null) : Json(x);
    return a;
}

void registriereApi(URLRouter r, Anwendung app) {
    string sym(HTTPServerRequest q) { return gueltigesSymbol(q.params["symbol"]); }
    void anzahl(HTTPServerResponse res, size_t n) { res.writeJsonBody(Json(["anzahl": Json(n)])); }
    void ok(HTTPServerResponse res) { res.writeJsonBody(Json(["ok": Json(true)])); }
    void setzen(HTTPServerRequest q, HTTPServerResponse res, string datum) {
        double wert;
        try wert = q.json["schluss"].to!double;
        catch (Exception e) throw new Eingabefehler("Kurs ungültig");
        anzahl(res, app.pflege.erfassen(sym(q), datum, wert));
    }

    r.get("/api/symbole", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        res.writeJsonBody(serializeToJson(app.auswertung.symbole()));
    });
    r.get("/api/kurse/:symbol", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        size_t f;
        try f = q.query.get("fenster", "20").to!size_t;
        catch (Exception e) throw new Eingabefehler("Fenster ungültig");
        auto a = app.auswertung.analyse(sym(q), q.query.get("von", ""), q.query.get("bis", ""), f);
        res.writeJsonBody(Json(["kennzahlen": serializeToJson(a.kennzahlen), "kurse": serializeToJson(a.kurse),
            "mittel": reihe(a.mittel), "max": reihe(a.max), "min": reihe(a.min), "vola": reihe(a.vola),
            "normiert": reihe(a.normiert), "sma50": reihe(a.sma50), "sma200": reihe(a.sma200)]));
    });
    r.post("/api/kurse/:symbol", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        const datum = q.json["datum"];
        setzen(q, res, datum.type == Json.Type.string ? datum.get!string : "");
    });
    r.post("/api/kurse/:symbol/abruf", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        anzahl(res, app.pflege.abrufen(sym(q)));
    });
    r.post("/api/kurse/:symbol/csv", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        anzahl(res, app.pflege.importieren(sym(q), ausCsv(q.bodyReader.readAllUTF8())));
    });
    r.get("/api/kurse/:symbol/:datum", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        res.writeJsonBody(serializeToJson(app.auswertung.einzeln(sym(q), q.params["datum"])));
    });
    r.put("/api/kurse/:symbol/:datum", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        setzen(q, res, q.params["datum"]);
    });
    r.delete_("/api/kurse/:symbol/:datum", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        app.pflege.loeschen(sym(q), q.params["datum"]); ok(res);
    });
    r.get("/api/uebersicht", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        Json zeile(Stand x) {
            auto j = serializeToJson(x);
            if (!x.datum.length) j["kurs"] = Json(null);
            return j;
        }
        res.writeJsonBody(Json(["indizes": Json(app.auswertung.indizes().map!(x => zeile(x)).array),
            "watchlist": Json(app.auswertung.watchlist().map!(x => zeile(x)).array)]));
    });
    r.get("/api/veraenderungen", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        auto aktien = app.auswertung.veraenderungen().map!(x => Json(["symbol": Json(x.symbol), "datum": Json(x.datum),
            "kurs": isNaN(x.kurs) ? Json(null) : Json(x.kurs), "werte": reihe(x.werte)])).array;
        res.writeJsonBody(Json(["perioden": serializeToJson(perioden), "aktien": Json(aktien)]));
    });
    r.post("/api/abruf", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        res.writeJsonBody(serializeToJson(app.pflege.alleAbrufen()));
    });
    r.post("/api/watchlist", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        res.writeJsonBody(serializeToJson(app.watchlist.aufnehmen(q.bodyReader.readAllUTF8())));
    });
    r.post("/api/watchlist/:symbol", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        app.watchlist.merken(sym(q)); ok(res);
    });
    r.delete_("/api/watchlist/:symbol", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        app.watchlist.vergessen(sym(q)); ok(res);
    });
}
