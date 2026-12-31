/// Composition Root: verbindet Adapter mit dem Kern
import std, vibe.vibe;
import std.process : environment;
import ports, application.dienst;
import adapters.sqlite, adapters.memory, adapters.quellen, adapters.web;

private KursSpeicher waehleSpeicher() {
    switch (environment.get("SPEICHER", "sqlite")) {
        case "memory": return new MemorySpeicher;
        case "datei": return new DateiSpeicher(environment.get("DB", "kurse.json"));
        case "sqlite": return new SqliteSpeicher(environment.get("DB", "kurse.db"));
        default: throw new Exception("SPEICHER muss memory, datei oder sqlite sein");
    }
}

private void taeglich(Dienst d) nothrow {
    while (true) {
        try {
            foreach (a; d.alleAbrufen())
                if (a.fehler.length) logWarn("Abruf %s fehlgeschlagen: %s", a.symbol, a.fehler);
            sleep(24.hours);
        } catch (Exception e) return;
    }
}

/// Startet den Server und liefert seine Adresse für das Desktop-Fenster
private string starte() {
    auto dienst = new Dienst(waehleSpeicher(), new Yahoo);
    dienst.berechnungenErgaenzen();
    auto cfg = new HTTPServerSettings;
    cfg.port = environment.get("PORT", "8080").to!ushort;
    version (Desktop) cfg.bindAddresses = ["127.0.0.1"];
    else cfg.bindAddresses = [environment.get("BIND", "127.0.0.1")];
    const zert = environment.get("TLS_CERT"), schluessel = environment.get("TLS_KEY");
    version (Desktop) {} else if (zert.length && schluessel.length) {
        cfg.tlsContext = createTLSContext(TLSContextKind.server);
        cfg.tlsContext.useCertificateChainFile(zert);
        cfg.tlsContext.usePrivateKeyFile(schluessel);
    }
    cfg.maxRequestSize = 50 * 1024 * 1024;
    cfg.errorPageHandler = toDelegate(&fehlerAlsJson);
    listenHTTP(cfg, baueRouter(dienst));
    runTask(() nothrow { taeglich(dienst); });
    return "http://127.0.0.1:" ~ cfg.port.to!string;
}

version (Desktop) {
    import core.thread, core.sync.semaphore;
    extern (C) nothrow @nogc { // C-API von github.com/webview/webview
        void* webview_create(int debugModus, void* fenster);
        void webview_set_title(void* w, const char* titel);
        void webview_set_size(void* w, int breite, int hoehe, int hinweis);
        void webview_navigate(void* w, const char* url);
        void webview_run(void* w);
        void webview_destroy(void* w);
    }

    void main() {
        string url, fehler;
        auto bereit = new Semaphore(0);
        // Das Fenster braucht den Hauptthread, vibe.d läuft daneben
        auto server = new Thread({
            try url = starte();
            catch (Exception e) fehler = e.msg;
            bereit.notify();
            if (!fehler.length) runEventLoop();
        });
        server.start();
        bereit.wait();
        enforce(!fehler.length, fehler);
        scope (exit) { exitEventLoop(true); server.join(); }
        auto w = webview_create(0, null);
        enforce(w !is null, "WebView konnte nicht gestartet werden");
        scope (exit) webview_destroy(w);
        webview_set_title(w, "Kursauswertung");
        webview_set_size(w, 1200, 800, 0);
        webview_navigate(w, url.toStringz);
        webview_run(w);
    }
} else {
    void main() {
        starte();
        runApplication();
    }
}
