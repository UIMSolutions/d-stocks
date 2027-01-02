/// Tagesschlusskurs und die Regeln für Symbole und Datumsangaben
module uim.myapp.domain.types.kurs;
import std.datetime.date : Date;
import std.regex : ctRegex, matchFirst;
import std.string : toUpper;
import uim.myapp.domain.exceptions.fehler;

struct Kurs { string datum; double schluss; } /// datum: JJJJ-MM-TT

string gueltigesSymbol(string roh) {
    auto s = roh.toUpper;
    if (s.matchFirst(ctRegex!`^[A-Z0-9.^=-]{1,20}$`).empty) throw new Eingabefehler("Ungültiges Symbol: " ~ roh);
    return s;
}

string gueltigesDatum(string roh) {
    try return Date.fromISOExtString(roh).toISOExtString;
    catch (Exception e) throw new Eingabefehler("Datum ungültig");
}
