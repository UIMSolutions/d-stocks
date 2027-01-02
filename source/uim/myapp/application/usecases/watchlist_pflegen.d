module uim.myapp.application.usecases.watchlist_pflegen;
import std.algorithm, std.array, std.regex : ctRegex, splitter;
import uim.myapp.domain.exceptions.fehler, uim.myapp.domain.types.kurs;
import uim.myapp.ports.repositories.kurs_repository, uim.myapp.ports.usecases.kurse;

final class WatchlistPflegen : Watchlist {
    private KursRepository speicher;
    this(KursRepository s) { speicher = s; }

    string[] aufnehmen(string text) {
        auto neu = text.splitter(ctRegex!`[\s,;]+`).filter!(x => x.length).map!(x => gueltigesSymbol(x)).array;
        if (!neu.length) throw new Eingabefehler("Keine Symbole angegeben");
        foreach (s; neu) speicher.merken(s);
        return neu;
    }
    void merken(string s) { speicher.merken(s); }
    void vergessen(string s) { speicher.vergessen(s); }
}
