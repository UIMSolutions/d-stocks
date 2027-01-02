/// Öffnet die SQLite-Datei, die sich alle Repositories teilen
module uim.myapp.persistence.storages.sqlite;
import d2sqlite3;

Database oeffneSqlite(string pfad) {
    auto db = Database(pfad);
    // WAL: schnelleres Schreiben, Lesen während Importen durch andere Prozesse
    db.run("PRAGMA busy_timeout=5000; PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL; PRAGMA cache_size=-65536;");
    return db;
}
