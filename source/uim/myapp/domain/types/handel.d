module uim.myapp.domain.types.handel;

/// Ein simulierter Handel mit einem Stück; ohne Verkaufsdatum ist die Position noch offen
struct Handel {
    size_t periode;
    string kaufDatum;
    double kaufKurs;
    string verkaufDatum;
    double verkaufKurs, gewinn, prozent;
    size_t tage; /// Haltedauer in Handelstagen, bei offenen Positionen bis zum letzten Kurs
}

struct Ergebnis {
    size_t periode, trades, gewinner, verlierer; /// nur abgeschlossene Trades
    double gewinn = 0, summeProzent = 0; /// einfache Summen
    double gesamtProzent = 0; /// Erlös jeweils voll wieder angelegt
    double offenProzent; /// Buchgewinn der offenen Position; NaN, wenn keine offen ist
    double haltenProzent; /// zum Vergleich: am ersten möglichen Tag gekauft und gehalten
}

