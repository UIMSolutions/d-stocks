module uim.myapp.ports.repositories.kurs_repository;
import uim.myapp.domain.types.berechnung, uim.myapp.domain.types.handel, uim.myapp.domain.types.kurs;

interface KursRepository {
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
