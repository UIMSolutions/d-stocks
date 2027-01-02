module uim.myapp.persistence.repositories.sqlite_benutzer;
import d2sqlite3;
import uim.foundation.core.option : Option;
import uim.myapp.domain.entities.benutzer, uim.myapp.persistence.mappers.benutzer_mapper, uim.myapp.persistence.records.benutzer_satz;
import uim.myapp.ports.repositories.benutzer_repository;

final class SqliteBenutzer : BenutzerRepository {
    private enum auswahl = "SELECT name, rolle, aktiv, kennwort, sitzung, schluessel, erstellt FROM benutzer ";
    private Database db;
    this(Database db) {
        this.db = db;
        db.run("CREATE TABLE IF NOT EXISTS benutzer(name TEXT PRIMARY KEY, rolle TEXT NOT NULL, aktiv INTEGER NOT NULL, "
            ~ "kennwort TEXT NOT NULL, sitzung TEXT NOT NULL, schluessel TEXT NOT NULL, erstellt TEXT NOT NULL) WITHOUT ROWID");
    }
    Option!Benutzer finde(string name) { return erster(lies("WHERE name=?", name)); }
    Option!Benutzer findeNachSchluessel(string hash) {
        return hash.length ? erster(lies("WHERE schluessel=?", hash)) : Option!Benutzer.none;
    }
    Benutzer[] alle() { return lies("ORDER BY name"); }
    void speichern(const Benutzer b) {
        const s = b.alsSatz; // leere Texte liest SQLite als null, geschrieben würden sie zu NULL
        db.execute("INSERT OR REPLACE INTO benutzer VALUES(?,?,?,?,?,ifnull(?,''),?)",
            s.name, s.rolle, s.aktiv, s.kennwort, s.sitzung, s.schluessel, s.erstellt);
    }
    void loeschen(string name) { db.execute("DELETE FROM benutzer WHERE name=?", name); }

    private Benutzer[] lies(Args...)(string bedingung, Args args) {
        Benutzer[] r;
        foreach (z; db.execute(auswahl ~ bedingung, args))
            r ~= BenutzerSatz(z.peek!string(0), z.peek!string(1), z.peek!bool(2), z.peek!string(3),
                z.peek!string(4), z.peek!string(5), z.peek!string(6)).alsBenutzer;
        return r;
    }
    private static Option!Benutzer erster(Benutzer[] b) {
        return b.length ? Option!Benutzer.some(b[0]) : Option!Benutzer.none;
    }
}
