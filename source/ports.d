/// Ports: Verträge zwischen Anwendungskern und Außenwelt
module ports;
import domain.analyse;

interface KursSpeicher {
    void speichern(string symbol, const Kurs[] kurse);
    Kurs[] laden(string symbol, string von, string bis); /// leere Grenze = offen
    Kurs[] letzte(string symbol, size_t anzahl); /// die jüngsten Kurse, aufsteigend
    void loeschen(string symbol, string datum);
    string[] symbole();
    /// Ersetzt alle Berechnungen des Symbols ab diesem Datum
    void berechnungenErsetzen(string symbol, string ab, const Berechnung[] neu);
    /// Ersetzt alle simulierten Trades und Ergebnisse des Symbols
    void simulationErsetzen(string symbol, const Handel[] handel, const Ergebnis[] ergebnisse);
    bool berechnungenVollstaendig(string symbol); /// zu jedem Kurs eine Berechnung
    void merken(string symbol);
    void vergessen(string symbol);
    string[] watchlist();
}

interface KursQuelle { Kurs[] holen(string symbol, string von); } /// von: JJJJ-MM-TT
