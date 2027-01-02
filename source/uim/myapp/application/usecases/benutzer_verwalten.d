module uim.myapp.application.usecases.benutzer_verwalten;
import std.algorithm, std.array, std.datetime.date : Date;
import uim.foundation.core.clock : IClock;
import uim.myapp.application.dtos.benutzer, uim.myapp.domain.entities.benutzer, uim.myapp.domain.enumerations.rolle;
import uim.myapp.domain.exceptions.fehler, uim.myapp.ports.repositories.benutzer_repository;
import uim.myapp.ports.services.sicherheit, uim.myapp.ports.usecases.benutzer;

final class BenutzerVerwalten : Benutzerverwaltung {
    private BenutzerRepository benutzer;
    private KennwortHasher hasher;
    private Geheimnisse geheimnisse;
    private IClock uhr;
    this(BenutzerRepository b, KennwortHasher h, Geheimnisse g, IClock uhr) {
        benutzer = b; hasher = h; geheimnisse = g; this.uhr = uhr;
    }

    BenutzerInfo[] alle() { return benutzer.alle().map!(b => b.info).array; }

    void anlegen(string name, string kennwort, Rolle rolle) {
        name = gueltigerName(name);
        pruefeKennwort(kennwort);
        const hash = hasher.hash(kennwort);
        if (benutzer.finde(name).hasValue) throw new Eingabefehler("Diesen Benutzer gibt es schon");
        benutzer.speichern(Benutzer(name, rolle, true, hash, geheimnisse.zufall(16), "",
            (cast(Date) uhr.now()).toISOExtString));
    }
    void rolleSetzen(string name, Rolle rolle) {
        auto b = lade(name);
        if (rolle != Rolle.admin) pruefeLetzterAdmin(b);
        b.rolle = rolle;
        benutzer.speichern(b);
    }
    void aktivSetzen(string name, bool aktiv) {
        auto b = lade(name);
        if (!aktiv) {
            pruefeLetzterAdmin(b);
            b.sitzung = geheimnisse.zufall(16);
        }
        b.aktiv = aktiv;
        benutzer.speichern(b);
    }
    /// Beendet alle Sitzungen und entzieht den API-Schlüssel: Anlass ist oft ein verlorener Zugang
    void kennwortSetzen(string name, string kennwort) {
        pruefeKennwort(kennwort);
        lade(name);
        const hash = hasher.hash(kennwort);
        auto b = lade(name);
        b.kennwortHash = hash;
        b.schluesselHash = "";
        b.sitzung = geheimnisse.zufall(16);
        benutzer.speichern(b);
    }
    void loeschen(string name) {
        pruefeLetzterAdmin(lade(name));
        benutzer.loeschen(name);
    }
    string ersterStart(string name, string kennwort) {
        if (benutzer.alle().length) return "";
        const erzeugt = kennwort.length ? "" : geheimnisse.zufall(10);
        anlegen(name, kennwort.length ? kennwort : erzeugt, Rolle.admin);
        return erzeugt;
    }
    string kennwortErzeugen(string name) {
        const k = geheimnisse.zufall(10);
        kennwortSetzen(name, k);
        return k;
    }

    private Benutzer lade(string name) {
        auto b = benutzer.finde(name);
        if (!b.hasValue) throw new NichtGefunden("Benutzer nicht gefunden");
        return b.get;
    }
    private void pruefeLetzterAdmin(const Benutzer b) {
        if (b.istAdmin && !benutzer.alle().canFind!(x => x.istAdmin && x.name != b.name))
            throw new Eingabefehler("Der letzte aktive Administrator muss erhalten bleiben");
    }
}
