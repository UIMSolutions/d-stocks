/// Treibender Adapter: REST und Weboberfläche
module adapters.web;
import std, vibe.vibe;
import application.dienst, adapters.quellen, adapters.mcp, adapters.odata;

private Json reihe(double[] w) {
    auto a = Json.emptyArray;
    foreach (x; w) a ~= isNaN(x) ? Json(null) : Json(x);
    return a;
}

URLRouter baueRouter(Dienst d) {
    auto r = new URLRouter;
    string sym(HTTPServerRequest q) { return Dienst.symbol(q.params["symbol"]); }
    void anzahl(HTTPServerResponse res, size_t n) { res.writeJsonBody(Json(["anzahl": Json(n)])); }
    void ok(HTTPServerResponse res) { res.writeJsonBody(Json(["ok": Json(true)])); }
    void setzen(HTTPServerRequest q, HTTPServerResponse res, string datum) {
        double wert;
        try wert = q.json["schluss"].to!double;
        catch (Exception e) throw new Eingabefehler("Kurs ungültig");
        anzahl(res, d.erfassen(sym(q), datum, wert));
    }

    r.get("/api/symbole", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        res.writeJsonBody(serializeToJson(d.speicher.symbole()));
    });
    r.get("/api/kurse/:symbol", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        size_t f;
        try f = q.query.get("fenster", "20").to!size_t;
        catch (Exception e) throw new Eingabefehler("Fenster ungültig");
        auto a = d.analyse(sym(q), q.query.get("von", ""), q.query.get("bis", ""), f);
        res.writeJsonBody(Json(["kennzahlen": serializeToJson(a.kennzahlen), "kurse": serializeToJson(a.kurse),
            "mittel": reihe(a.mittel), "max": reihe(a.max), "min": reihe(a.min), "vola": reihe(a.vola),
            "normiert": reihe(a.normiert), "sma50": reihe(a.sma50), "sma200": reihe(a.sma200)]));
    });
    r.post("/api/kurse/:symbol", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        const datum = q.json["datum"];
        setzen(q, res, datum.type == Json.Type.string ? datum.get!string : "");
    });
    r.post("/api/kurse/:symbol/abruf", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        anzahl(res, d.abrufen(sym(q)));
    });
    r.post("/api/kurse/:symbol/csv", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        anzahl(res, d.importieren(sym(q), ausCsv(q.bodyReader.readAllUTF8())));
    });
    r.get("/api/kurse/:symbol/:datum", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        res.writeJsonBody(serializeToJson(d.einzeln(sym(q), q.params["datum"])));
    });
    r.put("/api/kurse/:symbol/:datum", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        setzen(q, res, q.params["datum"]);
    });
    r.delete_("/api/kurse/:symbol/:datum", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        d.loeschen(sym(q), q.params["datum"]); ok(res);
    });
    r.get("/api/uebersicht", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        Json zeile(string s) {
            auto x = d.stand(s);
            auto j = serializeToJson(x);
            if (!x.datum.length) j["kurs"] = Json(null);
            return j;
        }
        res.writeJsonBody(Json(["indizes": Json(indizes.map!(s => zeile(s)).array),
            "watchlist": Json(d.speicher.watchlist().map!(s => zeile(s)).array)]));
    });
    r.get("/api/veraenderungen", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        auto aktien = d.uebersicht().map!(x => Json(["symbol": Json(x.symbol), "datum": Json(x.datum),
            "kurs": isNaN(x.kurs) ? Json(null) : Json(x.kurs), "werte": reihe(x.werte)])).array;
        res.writeJsonBody(Json(["perioden": serializeToJson(perioden), "aktien": Json(aktien)]));
    });
    r.post("/api/abruf", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        res.writeJsonBody(serializeToJson(d.alleAbrufen()));
    });
    r.post("/api/watchlist", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        res.writeJsonBody(serializeToJson(d.listeMerken(q.bodyReader.readAllUTF8())));
    });
    r.post("/api/watchlist/:symbol", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        d.speicher.merken(sym(q)); ok(res);
    });
    r.delete_("/api/watchlist/:symbol", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        d.speicher.vergessen(sym(q)); ok(res);
    });
    r.post("/mcp", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        mcpAnfrage(d.speicher, q, res);
    });
    r.get("/mcp", (scope HTTPServerRequest q, scope HTTPServerResponse res)  {
        res.writeBody("", HTTPStatus.methodNotAllowed, "text/plain");
    });
    registriere(r, d.speicher);
    r.get("*", serveStaticFiles("public/"));
    return r;
}

void fehlerAlsJson(HTTPServerRequest q, HTTPServerResponse res, HTTPServerErrorInfo info) @trusted {
    int code = info.code;
    if (cast(Eingabefehler) info.exception) code = 400;
    if (cast(NichtGefunden) info.exception) code = 404;
    const text = info.exception is null ? info.message : info.exception.msg.idup;
    if (q.requestURL.startsWith("/odata"))
        res.writeJsonBody(Json(["error": Json(["code": Json(code.to!string), "message": Json(text)])]), code);
    else
        res.writeJsonBody(Json(["statusMessage": Json(text)]), code);
}
