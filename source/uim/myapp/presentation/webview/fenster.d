/// Desktop-Fenster mit der C-API von github.com/webview/webview
module uim.myapp.presentation.webview.fenster;
version (Desktop):
import std.exception : enforce;
import std.string : toStringz;

private extern (C) nothrow @nogc {
    void* webview_create(int debugModus, void* fenster);
    void webview_set_title(void* w, const char* titel);
    void webview_set_size(void* w, int breite, int hoehe, int hinweis);
    void webview_navigate(void* w, const char* url);
    void webview_run(void* w);
    void webview_destroy(void* w);
}

/// Zeigt die Adresse an und kehrt zurück, wenn das Fenster geschlossen wird
void zeigeFenster(string titel, string url) {
    auto w = webview_create(0, null);
    enforce(w !is null, "WebView konnte nicht gestartet werden");
    scope (exit) webview_destroy(w);
    webview_set_title(w, titel.toStringz);
    webview_set_size(w, 1200, 800, 0);
    webview_navigate(w, url.toStringz);
    webview_run(w);
}
