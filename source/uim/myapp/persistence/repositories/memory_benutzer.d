/// Benutzer im Arbeitsspeicher und als JSON-Datei
module uim.myapp.persistence.repositories.memory_benutzer;
import std.algorithm, std.array, std.file : exists, readText;
import uim.foundation.core.option : Option;
import vibe.data.json;
import uim.myapp.domain.entities.benutzer, uim.myapp.persistence.mappers.benutzer_mapper, uim.myapp.persistence.records.benutzer_satz;
import uim.myapp.persistence.storages.datei, uim.myapp.ports.repositories.benutzer_repository;

class MemoryBenutzer : BenutzerRepository {
    protected Benutzer[string] benutzer;
    protected void geaendert() {}

    Option!Benutzer finde(string name) {
        auto b = name in benutzer;
        return b is null ? Option!Benutzer.none : Option!Benutzer.some(*b);
    }
    Option!Benutzer findeNachSchluessel(string hash) {
        foreach (b; benutzer) if (hash.length && b.schluesselHash == hash) return Option!Benutzer.some(b);
        return Option!Benutzer.none;
    }
    Benutzer[] alle() { return benutzer.values.sort!((a, b) => a.name < b.name).array; }
    void speichern(const Benutzer b) { benutzer[b.name] = b; geaendert(); }
    void loeschen(string name) { benutzer.remove(name); geaendert(); }
}

final class DateiBenutzer : MemoryBenutzer {
    private string pfad;
    this(string pfad) {
        this.pfad = pfad;
        if (!pfad.exists) return;
        foreach (s; deserializeJson!(BenutzerSatz[])(readText(pfad))) benutzer[s.name] = s.alsBenutzer;
    }
    protected override void geaendert() {
        ersetzeDatei(pfad, serializeToJson(alle().map!(b => b.alsSatz).array).toPrettyString(), true);
    }
}
