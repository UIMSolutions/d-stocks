/// OData v4, nur lesend: Kurse und Symbole
module uim.myapp.presentation.odata.odata;
import std.algorithm, std.array, std.conv : to;
import std.regex : matchFirst, regex;
import std.string : strip, toUpper;
import vibe.data.json, vibe.http.common, vibe.http.router, vibe.http.server, vibe.textfilter.urlencode;
import uim.myapp.domain.types.kurs, uim.myapp.ports.usecases.kurse;

private void json(scope HTTPServerResponse res, Json j) {
    res.headers["OData-Version"] = "4.0";
    res.writeJsonBody(j, HTTPStatus.ok, "application/json; odata.metadata=minimal");
}
private void pruefe(bool ok, string text) { enforceHTTP(ok, HTTPStatus.badRequest, text); }

/// Unterstützt: Symbol eq 'X' [and Datum ge|le|eq JJJJ-MM-TT]
private Kurs[] filtern(KursAuswertung kurse, string filter, out string symbol) {
    string von, bis;
    foreach (teil; filter.split(" and ")) {
        auto m = teil.strip.matchFirst(regex(`^(?:Symbol eq '([A-Za-z0-9.^=-]{1,20})'|Datum (ge|le|eq) (\d{4}-\d\d-\d\d))$`));
        pruefe(!m.empty, "$filter nicht unterstützt");
        if (m[1].length) symbol = m[1].toUpper;
        if (m[2] == "ge" || m[2] == "eq") von = m[3];
        if (m[2] == "le" || m[2] == "eq") bis = m[3];
    }
    pruefe(symbol.length > 0, "$filter braucht Symbol eq '...'");
    return kurse.kurse(symbol, von, bis);
}

void registriereOData(URLRouter router, KursAuswertung kurse) {
    router.get("/odata/", (scope HTTPServerRequest req, scope HTTPServerResponse res) {
        auto satz = (string n) => Json(["name": Json(n), "url": Json(n)]);
        json(res, Json(["@odata.context": Json("$metadata"), "value": Json([satz("Kurse"), satz("Symbole")])]));
    });
    router.get("/odata/$metadata", (scope HTTPServerRequest req, scope HTTPServerResponse res) {
        res.headers["OData-Version"] = "4.0";
        res.writeBody(`<?xml version="1.0" encoding="utf-8"?>
<edmx:Edmx Version="4.0" xmlns:edmx="http://docs.oasis-open.org/odata/ns/edmx"><edmx:DataServices>
<Schema Namespace="Kursauswertung" xmlns="http://docs.oasis-open.org/odata/ns/edm">
<EntityType Name="Kurs"><Key><PropertyRef Name="Symbol"/><PropertyRef Name="Datum"/></Key>
<Property Name="Symbol" Type="Edm.String" Nullable="false"/><Property Name="Datum" Type="Edm.Date" Nullable="false"/>
<Property Name="Schluss" Type="Edm.Double"/></EntityType>
<EntityType Name="Symbol"><Key><PropertyRef Name="Name"/></Key><Property Name="Name" Type="Edm.String" Nullable="false"/></EntityType>
<EntityContainer Name="Container"><EntitySet Name="Kurse" EntityType="Kursauswertung.Kurs"/>
<EntitySet Name="Symbole" EntityType="Kursauswertung.Symbol"/></EntityContainer>
</Schema></edmx:DataServices></edmx:Edmx>`, "application/xml");
    });
    router.get("/odata/Symbole", (scope HTTPServerRequest req, scope HTTPServerResponse res) {
        json(res, Json(["@odata.context": Json("$metadata#Symbole"),
            "value": Json(kurse.symbole().map!(s => Json(["Name": Json(s)])).array)]));
    });
    router.get("/odata/Kurse", (scope HTTPServerRequest req, scope HTTPServerResponse res) {
        foreach (p; req.query.byKeyValue)
            enforceHTTP(!p.key.startsWith("$") || ["$filter", "$orderby", "$top", "$skip", "$count", "$select"].canFind(p.key),
                HTTPStatus.notImplemented, p.key ~ " wird nicht unterstützt");
        string symbol;
        auto k = filtern(kurse, req.query.get("$filter", ""), symbol);
        const ordnung = req.query.get("$orderby", "Datum asc");
        pruefe(["Datum", "Datum asc", "Datum desc"].canFind(ordnung), "$orderby nur nach Datum");
        if (ordnung.endsWith("desc")) k.reverse();
        size_t zahl(string n, size_t standard) {
            try return req.query.get(n, standard.to!string).to!size_t;
            catch (Exception e) throw new HTTPStatusException(HTTPStatus.badRequest, n ~ " ungültig");
        }
        const skip = min(zahl("$skip", 0), k.length), top = zahl("$top", size_t.max);
        const n = min(top, k.length - skip, 5000);
        auto felder = req.query.get("$select", "Symbol,Datum,Schluss").split(",");
        auto werte = Json.emptyArray;
        foreach (x; k[skip .. skip + n]) {
            auto alle = Json(["Symbol": Json(symbol), "Datum": Json(x.datum), "Schluss": Json(x.schluss)]);
            auto zeile = Json.emptyObject;
            foreach (f; felder) { pruefe((f in alle.get!(Json[string])) !is null, "$select ungültig"); zeile[f] = alle[f]; }
            werte ~= zeile;
        }
        auto j = Json(["@odata.context": Json("$metadata#Kurse"), "value": werte]);
        if (req.query.get("$count", "") == "true") j["@odata.count"] = k.length;
        if (n == 5000 && top > n && skip + n < k.length) { // serverseitiges Blättern
            string[] q;
            foreach (p; req.query.byKeyValue)
                if (p.key != "$skip" && p.key != "$top") q ~= p.key ~ "=" ~ urlEncode(p.value);
            q ~= "$skip=" ~ (skip + n).to!string;
            if (top != size_t.max) q ~= "$top=" ~ (top - n).to!string;
            j["@odata.nextLink"] = "Kurse?" ~ q.join("&");
        }
        json(res, j);
    });
}
