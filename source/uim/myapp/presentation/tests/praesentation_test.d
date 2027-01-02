module uim.myapp.presentation.tests.praesentation_test;
version (unittest):
import std.exception : assertThrown;
import uim.myapp.application.dtos.kurse, uim.myapp.domain.exceptions.fehler, uim.myapp.domain.types.kurs;
import uim.myapp.presentation.http.csv, uim.myapp.presentation.web.benutzer, uim.myapp.presentation.web.seite;

unittest {
    assert(ausCsv("Datum;Schlusskurs\n1.2.2025;1.234,50\n") == [Kurs("2025-02-01", 1234.5)]);
    assert(ausCsv("Date,Close\n2025-02-01,10.5\n2025-02-02,null\n") == [Kurs("2025-02-01", 10.5)]);
    foreach (x; ["", "a;b\n1;2", "Date,Close\n2025-02-31,1", "Date,Close\n2025-02-01,abc", "Date,Close\n2025-02-01,-1"])
        assertThrown!Eingabefehler(ausCsv(x));

    assert(sicheresZiel("/kurse?symbol=A") == "/kurse?symbol=A");
    foreach (x; ["", "https://x.de", "//x.de", "/\\x.de", "/\t/x.de"]) assert(sicheresZiel(x) == "/");

    auto v = [Veraenderung("A", "", 1, [0.1]), Veraenderung("B", "", 1, [double.nan]), Veraenderung("C", "", 1, [0.3])];
    assert(v.sortiert(Sortierung(0, true))[0].symbol == "C" && v[2].symbol == "B");
    assert(v.sortiert(Sortierung(0, false))[0].symbol == "A" && v[2].symbol == "B");
}
