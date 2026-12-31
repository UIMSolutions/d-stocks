module adapters.sqlite;
import std.array : replicate;
import std.conv : text;
import std.algorithm.mutation : reverse;
import d2sqlite3, domain.analyse, ports;

final class SqliteSpeicher : KursSpeicher {
    private Database db;
    this(string pfad) {
        db = Database(pfad);
        // WAL: schnelleres Schreiben, Lesen während Importen durch andere Prozesse
        db.run("PRAGMA journal_mode=WAL; PRAGMA synchronous=NORMAL; PRAGMA cache_size=-65536;");
        db.run("CREATE TABLE IF NOT EXISTS kurs(symbol TEXT, datum TEXT, schluss REAL, PRIMARY KEY(symbol, datum)) WITHOUT ROWID");
        db.run("CREATE TABLE IF NOT EXISTS watchlist(symbol TEXT PRIMARY KEY)");
        string spalten;
        foreach (art; ["pct", "min", "max"])
            foreach (n; rechenPerioden) spalten ~= text(art, "_", n, " REAL, ");
        db.run("CREATE TABLE IF NOT EXISTS calculations(symbol TEXT, datum TEXT, " ~ spalten
            ~ "PRIMARY KEY(symbol, datum)) WITHOUT ROWID");
        spalten = null;
        foreach (n; normPerioden) spalten ~= text("norm_", n, " REAL, ");
        db.run("CREATE TABLE IF NOT EXISTS norm(symbol TEXT, datum TEXT, " ~ spalten
            ~ "PRIMARY KEY(symbol, datum)) WITHOUT ROWID");
        db.run("CREATE TABLE IF NOT EXISTS trade(symbol TEXT, periode INTEGER, kauf_datum TEXT, kauf_kurs REAL, "
            ~ "verkauf_datum TEXT, verkauf_kurs REAL, gewinn REAL, gewinn_pct REAL, tage INTEGER, "
            ~ "PRIMARY KEY(symbol, periode, kauf_datum)) WITHOUT ROWID");
        db.run("CREATE TABLE IF NOT EXISTS results(symbol TEXT, periode INTEGER, trades INTEGER, gewinner INTEGER, "
            ~ "verlierer INTEGER, gewinn REAL, summe_pct REAL, gesamt_pct REAL, offen_pct REAL, halten_pct REAL, "
            ~ "PRIMARY KEY(symbol, periode)) WITHOUT ROWID");
    }
    void merken(string s) { db.execute("INSERT OR IGNORE INTO watchlist VALUES(?)", s); }
    void vergessen(string s) { db.execute("DELETE FROM watchlist WHERE symbol=?", s); }
    string[] watchlist() {
        string[] r;
        foreach (z; db.execute("SELECT symbol FROM watchlist ORDER BY symbol")) r ~= z.peek!string(0);
        return r;
    }
    void speichern(string symbol, const Kurs[] kurse) {
        db.begin();
        scope (failure) db.rollback();
        auto s = db.prepare("INSERT OR REPLACE INTO kurs VALUES(?,?,?)");
        foreach (k; kurse) { s.inject(symbol, k.datum, k.schluss); }
        db.commit();
    }
    void berechnungenErsetzen(string symbol, string ab, const Berechnung[] neu) {
        db.begin();
        scope (failure) db.rollback();
        db.execute("DELETE FROM calculations WHERE symbol=? AND datum>=?", symbol, ab);
        db.execute("DELETE FROM norm WHERE symbol=? AND datum>=?", symbol, ab);
        auto sn = db.prepare("INSERT INTO norm VALUES(?,?" ~ ",?".replicate(normPerioden.length) ~ ")");
        // Reihenfolge wie in CREATE TABLE: pct_*, min_*, max_*; NaN speichert SQLite als NULL
        auto s = db.prepare("INSERT INTO calculations VALUES(?,?" ~ ",?".replicate(3 * rechenPerioden.length) ~ ")");
        foreach (ref b; neu) {
            s.bind(1, symbol);
            s.bind(2, b.datum);
            int i = 3;
            foreach (w; b.prozent) s.bind(i++, w);
            foreach (w; b.min) s.bind(i++, w);
            foreach (w; b.max) s.bind(i++, w);
            s.execute();
            s.reset();
            sn.bind(1, symbol);
            sn.bind(2, b.datum);
            foreach (j, w; b.norm) sn.bind(cast(int) j + 3, w);
            sn.execute();
            sn.reset();
        }
        db.commit();
    }
    void simulationErsetzen(string symbol, const Handel[] handel, const Ergebnis[] ergebnisse) {
        db.begin();
        scope (failure) db.rollback();
        db.execute("DELETE FROM trade WHERE symbol=?", symbol);
        db.execute("DELETE FROM results WHERE symbol=?", symbol);
        auto t = db.prepare("INSERT INTO trade VALUES(?,?,?,?,nullif(?,''),?,?,?,?)");
        foreach (ref h; handel)
            t.inject(symbol, cast(long) h.periode, h.kaufDatum, h.kaufKurs, h.verkaufDatum, h.verkaufKurs,
                h.gewinn, h.prozent, cast(long) h.tage);
        auto r = db.prepare("INSERT INTO results VALUES(?,?,?,?,?,?,?,?,?,?)");
        foreach (ref e; ergebnisse)
            r.inject(symbol, cast(long) e.periode, cast(long) e.trades, cast(long) e.gewinner,
                cast(long) e.verlierer, e.gewinn, e.summeProzent, e.gesamtProzent, e.offenProzent, e.haltenProzent);
        db.commit();
    }
    bool berechnungenVollstaendig(string s) {
        return db.execute("WITH k(n) AS (SELECT count(*) FROM kurs WHERE symbol=?1) SELECT "
            ~ "n = (SELECT count(*) FROM calculations WHERE symbol=?1) AND "
            ~ "n = (SELECT count(*) FROM norm WHERE symbol=?1) FROM k", s).oneValue!bool;
    }
    void loeschen(string s, string datum) { db.execute("DELETE FROM kurs WHERE symbol=? AND datum=?", s, datum); }
    Kurs[] letzte(string s, size_t anzahl) {
        Kurs[] r;
        foreach (z; db.execute("SELECT datum, schluss FROM kurs WHERE symbol=? ORDER BY datum DESC LIMIT ?", s, cast(long) anzahl))
            r ~= Kurs(z.peek!string(0), z.peek!double(1));
        r.reverse();
        return r;
    }
    Kurs[] laden(string symbol, string von, string bis) {
        Kurs[] r;
        foreach (z; db.execute("SELECT datum, schluss FROM kurs WHERE symbol=? AND datum BETWEEN ? AND ? ORDER BY datum",
                symbol, von.length ? von : "0000-01-01", bis.length ? bis : "9999-12-31"))
            r ~= Kurs(z.peek!string(0), z.peek!double(1));
        return r;
    }
    string[] symbole() {
        string[] r;
        foreach (z; db.execute("WITH RECURSIVE s(x) AS (SELECT min(symbol) FROM kurs UNION ALL "
                ~ "SELECT (SELECT min(symbol) FROM kurs WHERE symbol > x) FROM s WHERE x IS NOT NULL) "
                ~ "SELECT x FROM s WHERE x IS NOT NULL")) r ~= z.peek!string(0);
        return r;
    }
}
