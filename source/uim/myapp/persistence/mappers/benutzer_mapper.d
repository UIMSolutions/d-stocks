module uim.myapp.persistence.mappers.benutzer_mapper;
import std.conv : to;
import uim.foundation.core.enums : parseEnumName;
import uim.myapp.domain.entities.benutzer, uim.myapp.domain.enumerations.rolle, uim.myapp.persistence.records.benutzer_satz;

BenutzerSatz alsSatz(const Benutzer b) {
    return BenutzerSatz(b.name, b.rolle.to!string, b.aktiv, b.kennwortHash, b.sitzung, b.schluesselHash, b.erstellt);
}
Benutzer alsBenutzer(const BenutzerSatz s) { // eine unbekannte Rolle erhält die geringsten Rechte
    return Benutzer(s.name, parseEnumName(s.rolle, Rolle.benutzer), s.aktiv, s.kennwort, s.sitzung, s.schluessel, s.erstellt);
}
