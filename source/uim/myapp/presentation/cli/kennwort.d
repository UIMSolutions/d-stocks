/// Verwaltung auf der Kommandozeile: d-stocks kennwort NAME
module uim.myapp.presentation.cli.kennwort;
import std.stdio : stderr, writeln;
import uim.myapp.domain.exceptions.fehler, uim.myapp.ports.usecases.benutzer;

/// Setzt ein neues Zufallskennwort, zum Beispiel wenn der Administrator seines vergessen hat
int setzeKennwort(Benutzerverwaltung verwaltung, string name) {
    try writeln("Neues Kennwort für ", name, ": ", verwaltung.kennwortErzeugen(name));
    catch (Fachfehler e) {
        stderr.writeln(e.msg);
        return 1;
    }
    return 0;
}
