module uim.myapp.domain.entities.benutzer;
import std.range : walkLength;
import std.regex : ctRegex, matchFirst;
import std.string : strip, toLower;
import uim.myapp.domain.enumerations.rolle, uim.myapp.domain.exceptions.fehler;

struct Benutzer {
    string name; /// Identität, klein geschrieben
    Rolle rolle;
    bool aktiv = true;
    string kennwortHash;
    string sitzung; /// Kennung aller gültigen Sitzungen; ein neuer Wert beendet sie
    string schluesselHash; /// Fingerabdruck des API-Schlüssels, leer = keiner
    string erstellt; /// JJJJ-MM-TT

    bool istAdmin() const { return aktiv && rolle == Rolle.admin; }
}

string gueltigerName(string roh) {
    auto n = roh.strip.toLower;
    if (n.matchFirst(ctRegex!`^[a-z0-9][a-z0-9._-]{1,39}$`).empty)
        throw new Eingabefehler("Benutzername: 2 bis 40 Zeichen aus a-z, 0-9, Punkt, Unterstrich und Minus");
    return n;
}

void pruefeKennwort(string k) {
    if (k.length > 200 || k.walkLength < 10) throw new Eingabefehler("Kennwort: 10 bis 200 Zeichen");
}
