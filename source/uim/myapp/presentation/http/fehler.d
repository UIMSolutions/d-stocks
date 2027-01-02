/// Übersetzt Fehler in Antworten: JSON für Schnittstellen und htmx, sonst eine Seite
module uim.myapp.presentation.http.fehler;
import std.algorithm : canFind, startsWith;
import std.conv : to;
import vibe.core.log, vibe.data.json, vibe.http.server;
import uim.myapp.domain.exceptions.fehler, uim.myapp.presentation.http.zugang, uim.myapp.presentation.web.seite;

private int status(Throwable e, int sonst) {
    if (cast(Eingabefehler) e) return HTTPStatus.badRequest;
    if (cast(NichtGefunden) e) return HTTPStatus.notFound;
    if (cast(Anmeldefehler) e) return HTTPStatus.forbidden;
    if (cast(ZuVieleVersuche) e) return HTTPStatus.tooManyRequests;
    if (cast(Quellenfehler) e) return HTTPStatus.badGateway;
    return sonst;
}

void fehlerAntwort(HTTPServerRequest q, HTTPServerResponse res, HTTPServerErrorInfo info) @trusted {
    const code = status(info.exception, info.code);
    string text = info.exception is null ? info.message : info.exception.msg.idup;
    if (code == HTTPStatus.internalServerError) { // Einzelheiten gehören ins Log, nicht zum Aufrufer
        logError("%s %s: %s", q.method, q.requestPath.toString, info.exception is null ? info.message : info.exception.toString);
        text = "Interner Fehler";
    }
    const pfad = q.requestPath.toString;
    if (pfad.startsWith("/odata"))
        res.writeJsonBody(Json(["error": Json(["code": Json(code.to!string), "message": Json(text)])]), code);
    else if (!pfad.istSchnittstelle && "HX-Request" !in q.headers && q.headers.get("Accept", "").canFind("text/html")) {
        res.statusCode = code;
        auto seite = Seite("Fehler", "", q.angemeldet);
        res.render!("fehler.dt", seite, code, text);
    } else
        res.writeJsonBody(Json(["statusMessage": Json(text)]), code);
}
