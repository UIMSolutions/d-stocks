module uim.myapp.application.tests.benutzer_test;
version (unittest):
import core.time : days, hours, minutes;
import std.conv : to;
import std.datetime;
import std.exception : assertThrown;
import uim.foundation.core.clock : FixedClock;
import uim.myapp.application.services.anmeldebremse, uim.myapp.application.usecases.anmelden, uim.myapp.application.usecases.benutzer_verwalten;
import uim.myapp.domain.enumerations.rolle, uim.myapp.domain.exceptions.fehler;
import uim.myapp.infrastructure.security.jwt, uim.myapp.persistence.repositories.memory_benutzer, uim.myapp.ports.services.sicherheit;

private final class TestHasher : KennwortHasher {
    string hash(string k) { return "#" ~ k; }
    bool pruefen(string k, string h) { return h == "#" ~ k; }
}
private final class TestGeheimnisse : Geheimnisse {
    private int n;
    string zufall(size_t bytes) { return "zufallswert" ~ (++n).to!string; }
    string fingerabdruck(string g) { return "f:" ~ g; }
}

unittest {
    auto uhr = new FixedClock(SysTime(DateTime(2026, 1, 1), UTC()));
    auto repo = new MemoryBenutzer;
    auto g = new TestGeheimnisse;
    auto v = new BenutzerVerwalten(repo, new TestHasher, g, uhr);
    auto a = new Anmelden(repo, new TestHasher, g, new JwtDienst(uhr, 12.hours), new Anmeldebremse(uhr));

    // Erster Start: genau einmal ein Administrator mit erzeugtem Kennwort
    const start = v.ersterStart("Admin", "");
    assert(start.length && !v.ersterStart("admin", "").length && v.alle().length == 1);
    auto t = a.anmelden(" ADMIN ", start, "ip");
    assert(a.mitToken(t).get.istAdmin);

    // Regeln für neue Benutzer
    assertThrown!Eingabefehler(v.anlegen("admin", "lang genug!", Rolle.benutzer));
    assertThrown!Eingabefehler(v.anlegen("../x", "lang genug!", Rolle.benutzer));
    assertThrown!Eingabefehler(v.anlegen("eva", "kurz", Rolle.benutzer));
    v.anlegen("Eva", "lang genug!", Rolle.benutzer);
    auto e = a.anmelden("eva", "lang genug!", "ip");
    assert(!a.mitToken(e).get.istAdmin);

    // Der letzte Administrator bleibt; Rollen wirken sofort
    assertThrown!Eingabefehler(v.aktivSetzen("admin", false));
    assertThrown!Eingabefehler(v.rolleSetzen("admin", Rolle.benutzer));
    assertThrown!Eingabefehler(v.loeschen("admin"));
    v.rolleSetzen("eva", Rolle.admin);
    assert(a.mitToken(e).get.istAdmin);
    v.rolleSetzen("admin", Rolle.benutzer);
    v.rolleSetzen("admin", Rolle.admin);

    // Sperren beendet Sitzung und Schlüssel, Entsperren belebt die alte Sitzung nicht
    const s = a.schluesselErzeugen("eva");
    assert(a.mitSchluessel(s).get.name == "eva" && !a.mitSchluessel("").hasValue && !a.mitSchluessel("x").hasValue);
    v.aktivSetzen("eva", false);
    assert(!a.mitToken(e).hasValue && !a.mitSchluessel(s).hasValue);
    assertThrown!Anmeldefehler(a.anmelden("eva", "lang genug!", "ip"));
    v.aktivSetzen("eva", true);
    assert(!a.mitToken(e).hasValue && a.mitSchluessel(s).hasValue);

    // Neues Kennwort beendet andere Sitzungen; durch den Administrator auch den Schlüssel
    e = a.anmelden("eva", "lang genug!", "ip");
    assertThrown!Anmeldefehler(a.kennwortAendern("eva", "falsch", "noch ein langes", "ip"));
    auto e2 = a.kennwortAendern("eva", "lang genug!", "noch ein langes", "ip");
    assert(!a.mitToken(e).hasValue && a.mitToken(e2).hasValue && a.mitSchluessel(s).hasValue);
    v.kennwortSetzen("eva", "vom Administrator");
    assert(!a.mitToken(e2).hasValue && !a.mitSchluessel(s).hasValue);

    // Abmelden, Löschen und gleichnamiges Neuanlegen, Ablauf
    auto t2 = a.anmelden("admin", start, "ip");
    a.abmelden(t);
    assert(!a.mitToken(t).hasValue && a.mitToken(t2).hasValue);
    e = a.anmelden("eva", "vom Administrator", "ip");
    v.loeschen("eva");
    v.anlegen("eva", "vom Administrator", Rolle.benutzer);
    assert(!a.mitToken(e).hasValue);
    uhr.setTime(uhr.now() + 12.hours);
    assert(!a.mitToken(t2).hasValue);

    // Bremse: nach fünf Fehlversuchen gesperrt, andere Herkunft nicht, später wieder frei
    foreach (i; 0 .. 5) assertThrown!Anmeldefehler(a.anmelden("admin", "falsch", "ip"));
    assertThrown!ZuVieleVersuche(a.anmelden("admin", start, "ip"));
    a.anmelden("admin", start, "andere");
    uhr.setTime(uhr.now() + 6.minutes);
    a.anmelden("admin", start, "ip");
}
