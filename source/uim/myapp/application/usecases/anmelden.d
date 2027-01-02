module uim.myapp.application.usecases.anmelden;
import std.string : strip, toLower;
import uim.foundation.core.option : Option;
import uim.myapp.application.dtos.benutzer, uim.myapp.application.services.anmeldebremse;
import uim.myapp.domain.entities.benutzer, uim.myapp.domain.exceptions.fehler;
import uim.myapp.ports.repositories.benutzer_repository, uim.myapp.ports.services.sicherheit, uim.myapp.ports.usecases.benutzer;

final class Anmelden : Anmeldung, Konto {
    private BenutzerRepository benutzer;
    private KennwortHasher hasher;
    private Geheimnisse geheimnisse;
    private TokenDienst token;
    private Anmeldebremse bremse;
    private string attrappe; // gleiche Rechenzeit, auch wenn es den Namen nicht gibt

    this(BenutzerRepository b, KennwortHasher h, Geheimnisse g, TokenDienst t, Anmeldebremse bremse) {
        benutzer = b; hasher = h; geheimnisse = g; token = t; this.bremse = bremse;
        attrappe = h.hash(g.zufall(16));
    }

    string anmelden(string name, string kennwort, string herkunft) {
        return sitzung(pruefe(name.strip.toLower, kennwort, herkunft));
    }
    void abmelden(string t) { token.sperren(t); }

    Option!BenutzerInfo mitToken(string t) {
        auto angabe = token.pruefen(t);
        if (!angabe.hasValue) return typeof(return).none;
        auto b = benutzer.finde(angabe.get.name);
        if (!b.hasValue || !b.get.aktiv || b.get.sitzung != angabe.get.sitzung) return typeof(return).none;
        return typeof(return).some(b.get.info);
    }
    Option!BenutzerInfo mitSchluessel(string schluessel) {
        if (!schluessel.length) return typeof(return).none;
        auto b = benutzer.findeNachSchluessel(geheimnisse.fingerabdruck(schluessel));
        if (!b.hasValue || !b.get.aktiv) return typeof(return).none;
        return typeof(return).some(b.get.info);
    }

    string kennwortAendern(string name, string bisher, string neu, string herkunft) {
        pruefeKennwort(neu);
        pruefe(name, bisher, herkunft, "Bisheriges Kennwort falsch");
        const hash = hasher.hash(neu);
        auto b = lade(name); // erst nach dem Rechnen laden, andere Änderungen bleiben so erhalten
        b.kennwortHash = hash;
        b.sitzung = geheimnisse.zufall(16);
        benutzer.speichern(b);
        return sitzung(b);
    }
    string schluesselErzeugen(string name) {
        auto b = lade(name);
        const schluessel = "dst_" ~ geheimnisse.zufall(32);
        b.schluesselHash = geheimnisse.fingerabdruck(schluessel);
        benutzer.speichern(b);
        return schluessel;
    }
    void schluesselLoeschen(string name) {
        auto b = lade(name);
        b.schluesselHash = "";
        benutzer.speichern(b);
    }

    private string sitzung(const Benutzer b) { return token.ausstellen(Sitzungsangabe(b.name, b.sitzung)); }
    private Benutzer lade(string name) {
        auto b = benutzer.finde(name);
        if (!b.hasValue) throw new NichtGefunden("Benutzer nicht gefunden");
        return b.get;
    }
    private Benutzer pruefe(string name, string kennwort, string herkunft,
            string meldung = "Benutzername oder Kennwort falsch") {
        const schluessel = name ~ "|" ~ herkunft;
        bremse.versuch(schluessel);
        auto b = benutzer.finde(name);
        const hash = b.hasValue ? b.get.kennwortHash : attrappe;
        // Lange Eingaben nicht rechnen; es kann kein so langes Kennwort geben
        const passt = kennwort.length <= 200 && hasher.pruefen(kennwort, hash);
        // Während des Rechnens kann das Konto geändert worden sein
        b = benutzer.finde(name);
        if (!passt || !b.hasValue || !b.get.aktiv || b.get.kennwortHash != hash) throw new Anmeldefehler(meldung);
        bremse.erfolg(schluessel);
        return b.get;
    }
}
