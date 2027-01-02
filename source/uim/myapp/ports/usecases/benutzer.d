/// Anwendungsfälle rund um Anmeldung und Benutzer
module uim.myapp.ports.usecases.benutzer;
import uim.foundation.core.option : Option;
import uim.myapp.application.dtos.benutzer, uim.myapp.domain.enumerations.rolle;

interface Anmeldung {
    string anmelden(string name, string kennwort, string herkunft); /// liefert ein Token
    void abmelden(string token);
    Option!BenutzerInfo mitToken(string token);
    Option!BenutzerInfo mitSchluessel(string schluessel);
}

interface Konto {
    /// Beendet alle Sitzungen und liefert das Token einer neuen
    string kennwortAendern(string name, string bisher, string neu, string herkunft);
    string schluesselErzeugen(string name); /// ersetzt einen vorhandenen
    void schluesselLoeschen(string name);
}

interface Benutzerverwaltung {
    BenutzerInfo[] alle();
    void anlegen(string name, string kennwort, Rolle rolle);
    void rolleSetzen(string name, Rolle rolle);
    void aktivSetzen(string name, bool aktiv);
    void kennwortSetzen(string name, string kennwort);
    void loeschen(string name);
    /// Legt den ersten Administrator an, wenn es keinen Benutzer gibt; liefert ein erzeugtes Kennwort
    string ersterStart(string name, string kennwort);
    string kennwortErzeugen(string name); /// setzt und liefert ein Zufallskennwort
}
