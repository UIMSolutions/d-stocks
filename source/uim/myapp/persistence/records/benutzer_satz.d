module uim.myapp.persistence.records.benutzer_satz;

/// Gespeicherte Form eines Benutzers in SQLite und JSON
struct BenutzerSatz {
    string name, rolle;
    bool aktiv;
    string kennwort, sitzung, schluessel, erstellt;
}
