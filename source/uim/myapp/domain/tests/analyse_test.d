module uim.myapp.domain.tests.analyse_test;
version (unittest):
import std.math;
import uim.myapp.domain.services.berechnungen, uim.myapp.domain.services.handelssimulation, uim.myapp.domain.services.kennzahlen;
import uim.myapp.domain.types.kurs;

unittest {
    auto k = [Kurs("2025-01-01", 100), Kurs("2025-01-02", 50), Kurs("2025-01-03", 110)];
    auto v = veraenderungen(k, [1, 2, 3]);
    assert(isClose(v[0], 1.2) && isClose(v[1], 0.1) && isNaN(v[2]));
}

unittest {
    auto k = [Kurs("1", 100), Kurs("2", 50), Kurs("3", 110), Kurs("4", 90), Kurs("5", 80), Kurs("6", 120)];
    auto b = berechnen(k);
    assert(isNaN(b[0].prozent[0]) && b[0].min[0] == 100 && b[0].max[0] == 100);
    assert(isClose(b[1].prozent[0], -50.0));
    assert(isNaN(b[3].min[1]) && b[4].min[1] == 50 && b[4].max[1] == 110);
    assert(isNaN(b[4].prozent[1]) && isClose(b[5].prozent[1], 20.0) && isNaN(b[5].max[2]));
}

unittest {
    import std.algorithm : filter;
    import std.array : array;
    import std.conv : to;
    // Seitwärts bei 100/101, ab Tag 200: neues Tief, Kauf am Tag danach, neues Hoch, Verkauf am Tag danach
    Kurs[] k;
    foreach (i; 0 .. 200) k ~= Kurs((1000 + i).to!string, 100 + i % 2);
    assert(!simulieren(k, berechnen(k)).length && !summieren(k, null).length);
    foreach (i, x; [90.0, 80, 95, 120, 100, 70, 75]) k ~= Kurs((1200 + i).to!string, x);
    auto b = berechnen(k);
    assert(b[200].norm[0] == 0 && b[203].norm[0] == 1 && isClose(b[202].norm[0], 15.0 / 21));
    auto h = simulieren(k, b);
    auto kurz = h.filter!(x => x.periode == 200).array;
    assert(kurz.length == 2);
    assert(kurz[0].kaufDatum == "1201" && kurz[0].verkaufDatum == "1204" && kurz[0].tage == 3);
    assert(isClose(kurz[0].gewinn, 20.0) && isClose(kurz[0].prozent, 25.0));
    assert(kurz[1].kaufDatum == "1206" && !kurz[1].verkaufDatum.length);
    auto e = summieren(k, h)[$ - 1];
    assert(e.periode == 200 && e.trades == 1 && e.gewinner == 1 && isClose(e.gesamtProzent, 25.0));
    assert(e.offenProzent == 0 && isClose(e.haltenProzent, (75.0 / 80 - 1) * 100));
}

unittest {
    auto k = [Kurs("2025-01-01", 100), Kurs("2025-01-02", 50), Kurs("2025-01-03", 110)];
    assert(isClose(auswerten(k).rendite, 0.1));
    assert(isClose(auswerten(k).maxDrawdown, -0.5));
    assert(isClose(sma(k, 2)[1], 75.0));
}

unittest {
    auto k = [Kurs("2025-01-01", 4), Kurs("2025-01-02", 8), Kurs("2025-01-03", 6), Kurs("2025-01-06", 2)];
    assert(gleitExtrem(k, 2, true)[1 .. $] == [8.0, 8, 6]);
    assert(gleitExtrem(k, 2, false)[1 .. $] == [4.0, 6, 2]);
    assert(isClose(normiert(k)[1], 200.0));
    assert(isNaN(gleitVola(k, 2)[1]) && !isNaN(gleitVola(k, 2)[2]));
}

