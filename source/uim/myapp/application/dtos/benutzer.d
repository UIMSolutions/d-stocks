module uim.myapp.application.dtos.benutzer;
import uim.myapp.domain.entities.benutzer, uim.myapp.domain.enumerations.rolle;

/// Benutzer ohne Geheimnisse
struct BenutzerInfo {
    string name;
    Rolle rolle;
    bool aktiv, hatSchluessel;
    string erstellt;

    bool istAdmin() const { return aktiv && rolle == Rolle.admin; }
}

BenutzerInfo info(const Benutzer b) {
    return BenutzerInfo(b.name, b.rolle, b.aktiv, b.schluesselHash.length > 0, b.erstellt);
}
