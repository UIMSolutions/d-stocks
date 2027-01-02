/// Anwendungsfälle rund um Kurse, wie die Präsentation sie sieht
module uim.myapp.ports.usecases.kurse;
import uim.myapp.application.dtos.kurse, uim.myapp.domain.types.kurs;

interface KursPflege {
    size_t erfassen(string symbol, string datum, double schluss);
    size_t importieren(string symbol, Kurs[] kurse);
    void loeschen(string symbol, string datum);
    size_t abrufen(string symbol); /// Anzahl neuer Tage
    Abruf[] alleAbrufen();
    void berechnungenErgaenzen();
}

interface KursAuswertung {
    string[] symbole();
    Kurs[] kurse(string symbol, string von, string bis);
    Kurs[] letzte(string symbol, size_t anzahl);
    Kurs einzeln(string symbol, string datum);
    Analyse analyse(string symbol, string von, string bis, size_t fenster);
    Stand[] indizes();
    Stand[] watchlist();
    Veraenderung[] veraenderungen();
}

interface Watchlist {
    string[] aufnehmen(string text); /// mehrere Symbole; bei einem Fehler keines
    void merken(string symbol);
    void vergessen(string symbol);
}
