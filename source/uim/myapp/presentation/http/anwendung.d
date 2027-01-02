module uim.myapp.presentation.http.anwendung;
import uim.myapp.ports.usecases.benutzer, uim.myapp.ports.usecases.kurse;

/// Die Anwendungsfälle, die der Präsentation zur Verfügung stehen
struct Anwendung {
    KursPflege pflege;
    KursAuswertung auswertung;
    Watchlist watchlist;
    Anmeldung anmeldung; /// null im Desktop-Fenster: dort gibt es weder Anmeldung noch Benutzer
    Konto konto;
    Benutzerverwaltung verwaltung;

    bool mitAnmeldung() const { return anmeldung !is null; }
}
