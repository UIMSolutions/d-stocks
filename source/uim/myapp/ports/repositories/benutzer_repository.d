module uim.myapp.ports.repositories.benutzer_repository;
import uim.foundation.core.option : Option;
import uim.myapp.domain.entities.benutzer;

interface BenutzerRepository {
    Option!Benutzer finde(string name);
    Option!Benutzer findeNachSchluessel(string schluesselHash);
    Benutzer[] alle(); /// nach Name sortiert
    void speichern(const Benutzer b); /// anlegen oder ersetzen
    void loeschen(string name);
}
