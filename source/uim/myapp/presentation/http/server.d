/// Router und HTTP-Listener
module uim.myapp.presentation.http.server;
import std.algorithm : canFind;
import std.functional : toDelegate;
import vibe.core.log, vibe.http.fileserver, vibe.http.router, vibe.http.server, vibe.stream.tls;
import uim.myapp.infrastructure.configuration.einstellungen;
import uim.myapp.presentation.http.anwendung, uim.myapp.presentation.http.fehler, uim.myapp.presentation.http.zugang;
import uim.myapp.presentation.mcp.mcp, uim.myapp.presentation.odata.odata, uim.myapp.presentation.rest.api;
import uim.myapp.presentation.web.benutzer, uim.myapp.presentation.web.seiten;

URLRouter baueRouter(Anwendung app, Zugang zugang) {
    auto r = new URLRouter;
    // Die Reihenfolge ist der Schutz: Was vor zugang.pruefen steht, ist öffentlich
    r.any("*", (scope HTTPServerRequest q, scope HTTPServerResponse res) { sicherheitskopf(q, res); });
    r.get("/static/*", serveStaticFiles("public/", new HTTPFileServerSettings("/static/")));
    if (app.mitAnmeldung) registriereAnmeldung(r, app, zugang);
    r.any("*", (scope HTTPServerRequest q, scope HTTPServerResponse res) { zugang.pruefen(q, res); });
    if (app.mitAnmeldung) registriereBenutzer(r, app, zugang);
    registriereSeiten(r, app);
    registriereApi(r, app);
    registriereOData(r, app.auswertung);
    registriereMcp(r, app.auswertung);
    return r;
}

void lausche(Einstellungen e, URLRouter router) {
    auto cfg = new HTTPServerSettings;
    cfg.port = e.port;
    cfg.bindAddresses = [e.bind];
    if (e.tls) {
        cfg.tlsContext = createTLSContext(TLSContextKind.server);
        cfg.tlsContext.useCertificateChainFile(e.tlsCert);
        cfg.tlsContext.usePrivateKeyFile(e.tlsKey);
    } else if (!["127.0.0.1", "::1", "localhost"].canFind(e.bind))
        logWarn("Ohne HTTPS gehen Kennwörter unverschlüsselt durch das Netz. TLS_CERT und TLS_KEY setzen.");
    cfg.maxRequestSize = 50 * 1024 * 1024;
    cfg.errorPageHandler = toDelegate(&fehlerAntwort);
    listenHTTP(cfg, router);
}
