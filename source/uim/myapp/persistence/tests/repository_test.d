module uim.myapp.persistence.tests.repository_test;
version (unittest):
import std.conv : octal;
import std.file, std.path : buildPath;
import std.process : thisProcessID;
import std.conv : to;
import uim.myapp.domain.entities.benutzer, uim.myapp.domain.enumerations.rolle, uim.myapp.domain.types.kurs;
import uim.myapp.persistence.repositories.memory_benutzer, uim.myapp.persistence.repositories.memory_kurse;
import uim.myapp.persistence.repositories.sqlite_benutzer, uim.myapp.persistence.repositories.sqlite_kurse;
import uim.myapp.persistence.storages.sqlite, uim.myapp.ports.repositories.benutzer_repository, uim.myapp.ports.repositories.kurs_repository;

private void pruefeKurse(KursRepository m) {
    m.speichern("A", [Kurs("2025-01-02", 2), Kurs("2025-01-01", 1)]);
    m.speichern("B", [Kurs("2025-01-02", 5)]);
    assert(m.laden("A", "", "") == [Kurs("2025-01-01", 1), Kurs("2025-01-02", 2)]);
    assert(m.laden("A", "2025-01-02", "").length == 1 && m.symbole() == ["A", "B"]);
    m.loeschen("A", "2025-01-01");
    assert(m.letzte("A", 2) == [Kurs("2025-01-02", 2)]);
    m.merken("Z"); m.merken("A"); m.merken("A"); m.vergessen("Z");
    assert(m.watchlist() == ["A"]);
}
private void pruefeBenutzer(BenutzerRepository r) {
    auto eva = Benutzer("eva", Rolle.admin, true, "h", "s", "k", "2026-01-01");
    r.speichern(eva);
    r.speichern(Benutzer("adam", Rolle.benutzer, false, "h2", "s2", "", "2026-01-02"));
    assert(r.finde("eva").get == eva && !r.finde("x").hasValue);
    assert(r.findeNachSchluessel("k").get == eva && !r.findeNachSchluessel("").hasValue);
    assert(r.alle().length == 2 && r.alle()[0].name == "adam" && !r.alle()[0].aktiv);
    r.speichern(r.finde("adam").get); // ohne Schlüssel gelesen und zurückgeschrieben
    eva.rolle = Rolle.benutzer;
    r.speichern(eva);
    assert(r.finde("eva").get == eva);
    r.loeschen("adam");
    assert(r.alle() == [eva]);
}

unittest {
    const ordner = buildPath(tempDir, "d-stocks-test-" ~ thisProcessID.to!string);
    mkdirRecurse(ordner);
    scope (exit) rmdirRecurse(ordner);
    const k = ordner.buildPath("k.json"), b = ordner.buildPath("b.json");

    pruefeKurse(new MemoryKurse);
    pruefeKurse(new DateiKurse(k));
    assert(new DateiKurse(k).watchlist() == ["A"]);
    pruefeBenutzer(new MemoryBenutzer);
    pruefeBenutzer(new DateiBenutzer(b));
    assert(new DateiBenutzer(b).finde("eva").hasValue); // nach Neustart noch da
    version (Posix) assert((getAttributes(b) & octal!777) == octal!600);

    auto db = oeffneSqlite(":memory:");
    pruefeKurse(new SqliteKurse(db));
    pruefeBenutzer(new SqliteBenutzer(db));
}
