/// MCP-Server (Streamable HTTP): nur lesender Zugriff für KI-Assistenten
module uim.myapp.presentation.mcp.mcp;
import std.exception : enforce;
import std.regex : matchFirst, regex;
import std.string : toUpper;
import vibe.data.json, vibe.http.common, vibe.http.router, vibe.http.server;
import uim.myapp.domain.services.kennzahlen : auswerten;
import uim.myapp.ports.usecases.kurse;

void registriereMcp(URLRouter r, KursAuswertung kurse) {
    r.post("/mcp", (scope HTTPServerRequest q, scope HTTPServerResponse res) { mcpAnfrage(kurse, q, res); });
    r.get("/mcp", (scope HTTPServerRequest q, scope HTTPServerResponse res) {
        res.writeBody("", HTTPStatus.methodNotAllowed, "text/plain");
    });
}

private Json werkzeug(string name, string text, string[] pflicht, string[] optional = null) {
    auto felder = Json.emptyObject;
    foreach (f; pflicht ~ optional) felder[f] = Json(["type": Json("string")]);
    return Json(["name": Json(name), "description": Json(text), "inputSchema": Json([
        "type": Json("object"), "properties": felder, "required": serializeToJson(pflicht)])]);
}

private Json ausfuehren(KursAuswertung kurse, string name, Json a) {
    if (name == "symbole") return serializeToJson(kurse.symbole());
    auto arg = (string n) => a[n].type == Json.Type.string ? a[n].get!string : "";
    auto k = kurse.kurse(arg("symbol").toUpper, arg("von"), arg("bis"));
    enforce(k.length >= 2, "Zu wenige Kurse für dieses Symbol im Zeitraum");
    if (name == "auswertung") return serializeToJson(auswerten(k));
    enforce(name == "kurse", "Unbekanntes Werkzeug");
    return serializeToJson(k[$ > 500 ? $ - 500 : 0 .. $]); // Antwort begrenzen
}

private void mcpAnfrage(KursAuswertung kurse, scope HTTPServerRequest req, scope HTTPServerResponse res) {
    // Schutz vor DNS-Rebinding: Browser-Anfragen nur von lokalen Seiten
    const herkunft = req.headers.get("Origin", "");
    enforceHTTP(!herkunft.length || !herkunft.matchFirst(regex(`^https?://(localhost|127\.0\.0\.1)(:\d+)?$`)).empty,
        HTTPStatus.forbidden, "Origin nicht erlaubt");
    auto q = req.json;
    enforceHTTP(q.type == Json.Type.object && q["method"].type == Json.Type.string,
        HTTPStatus.badRequest, "Kein JSON-RPC");
    if (q["id"].type == Json.Type.undefined) { // Benachrichtigung
        res.statusCode = HTTPStatus.accepted;
        res.writeVoidBody();
        return;
    }
    auto antwort = Json(["jsonrpc": Json("2.0"), "id": q["id"]]);
    switch (q["method"].get!string) {
        case "initialize":
            antwort["result"] = Json([
                "protocolVersion": Json("2025-03-26"),
                "capabilities": Json(["tools": Json.emptyObject]),
                "serverInfo": Json(["name": Json("kursauswertung"), "version": Json("1.0")])]);
            break;
        case "ping":
            antwort["result"] = Json.emptyObject;
            break;
        case "tools/list":
            antwort["result"] = Json(["tools": Json([
                werkzeug("symbole", "Gespeicherte Aktiensymbole", []),
                werkzeug("auswertung", "Kennzahlen (Anteile, 0.1 = 10 %). Datum JJJJ-MM-TT", ["symbol"], ["von", "bis"]),
                werkzeug("kurse", "Schlusskurse, höchstens die letzten 500", ["symbol"], ["von", "bis"])])]);
            break;
        case "tools/call":
            string text;
            bool fehler;
            try text = ausfuehren(kurse, q["params"]["name"].get!string, q["params"]["arguments"]).toString();
            catch (Exception e) { text = e.msg; fehler = true; }
            antwort["result"] = Json(["isError": Json(fehler),
                "content": Json([Json(["type": Json("text"), "text": Json(text)])])]);
            break;
        default:
            antwort["error"] = Json(["code": Json(-32601), "message": Json("Methode unbekannt")]);
    }
    res.writeJsonBody(antwort);
}
