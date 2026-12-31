/// Fachlogik ohne Abhängigkeit zu Web oder Datenbank
module domain.analyse;
import std.math, std.datetime.date : Date;

struct Kurs { string datum; double schluss; } // datum: JJJJ-MM-TT


struct Kennzahlen {
    double rendite = 0, renditeProJahr = 0, volatilitaet = 0, maxDrawdown = 0, hoch = 0, tief = 0;
}

Kennzahlen auswerten(const Kurs[] k) {
    Kennzahlen r;
    if (k.length < 2) return r;
    double spitze = k[0].schluss, summe = 0, quadrate = 0;
    r.hoch = r.tief = spitze;
    foreach (i; 1 .. k.length) {
        const p = k[i].schluss;
        const x = log(p / k[i - 1].schluss);
        summe += x; quadrate += x * x;
        spitze = fmax(spitze, p);
        r.maxDrawdown = fmin(r.maxDrawdown, p / spitze - 1);
        r.hoch = fmax(r.hoch, p); r.tief = fmin(r.tief, p);
    }
    const n = k.length - 1;
    r.rendite = k[$ - 1].schluss / k[0].schluss - 1;
    const tage = (Date.fromISOExtString(k[$ - 1].datum) - Date.fromISOExtString(k[0].datum)).total!"days";
    // Unter einem Jahr wäre eine Hochrechnung irreführend
    r.renditeProJahr = tage >= 365 ? pow(1 + r.rendite, 365.25 / tage) - 1 : r.rendite;
    if (n > 1) r.volatilitaet = sqrt(fmax(0.0, (quadrate - summe * summe / n) / (n - 1)) * 252);
    return r;
}

/// Veränderung gegenüber dem Schlusskurs vor n Handelstagen; NaN, wenn die Reihe zu kurz ist
double[] veraenderungen(const Kurs[] k, const size_t[] perioden) {
    auto r = new double[perioden.length];
    foreach (i, n; perioden)
        if (k.length > n) r[i] = k[$ - 1].schluss / k[$ - 1 - n].schluss - 1;
    return r;
}

unittest {
    auto k = [Kurs("2025-01-01", 100), Kurs("2025-01-02", 50), Kurs("2025-01-03", 110)];
    auto v = veraenderungen(k, [1, 2, 3]);
    assert(isClose(v[0], 1.2) && isClose(v[1], 0.1) && isNaN(v[2]));
}

/// Zeiträume der gespeicherten Berechnungen in Handelstagen
immutable size_t[] rechenPerioden = [1, 5, 10, 20, 50, 100, 200];
immutable size_t[] normPerioden = rechenPerioden[1 .. $]; // an einem einzelnen Tag ist Min = Max

/// Werte eines Handelstags je Zeitraum aus rechenPerioden; NaN, wenn die Reihe zu kurz ist
struct Berechnung {
    string datum;
    double[rechenPerioden.length] prozent; /// Veränderung gegenüber dem Kurs vor n Tagen, 1.5 = 1,5 %
    double[rechenPerioden.length] min, max; /// der letzten n Schlusskurse einschließlich dieses Tages
    double[normPerioden.length] norm; /// Lage zwischen Minimum (0) und Maximum (1); NaN, wenn beide gleich sind
}

Berechnung[] berechnen(const Kurs[] k) {
    auto r = new Berechnung[k.length];
    foreach (i, x; k) r[i].datum = x.datum;
    foreach (p, n; rechenPerioden) {
        const tief = gleitExtrem(k, n, false), hoch = gleitExtrem(k, n, true);
        foreach (i; 0 .. k.length) {
            r[i].min[p] = tief[i];
            r[i].max[p] = hoch[i];
            if (i >= n) r[i].prozent[p] = (k[i].schluss / k[i - n].schluss - 1) * 100;
            if (p > 0 && hoch[i] > tief[i]) r[i].norm[p - 1] = (k[i].schluss - tief[i]) / (hoch[i] - tief[i]);
        }
    }
    return r;
}

unittest {
    auto k = [Kurs("1", 100), Kurs("2", 50), Kurs("3", 110), Kurs("4", 90), Kurs("5", 80), Kurs("6", 120)];
    auto b = berechnen(k);
    assert(isNaN(b[0].prozent[0]) && b[0].min[0] == 100 && b[0].max[0] == 100);
    assert(isClose(b[1].prozent[0], -50.0));
    assert(isNaN(b[3].min[1]) && b[4].min[1] == 50 && b[4].max[1] == 110);
    assert(isNaN(b[4].prozent[1]) && isClose(b[5].prozent[1], 20.0) && isNaN(b[5].max[2]));
}

enum handelsVorlauf = 200; /// so viele Kurse müssen vor dem Signaltag vorliegen
enum kaufSchwelle = 0.0; /// Kauf bei norm <= Schwelle, also am Minimum des Zeitraums
enum verkaufSchwelle = 1.0; /// Verkauf bei norm >= Schwelle, also am Maximum

/// Ein simulierter Handel mit einem Stück; ohne Verkaufsdatum ist die Position noch offen
struct Handel {
    size_t periode;
    string kaufDatum;
    double kaufKurs;
    string verkaufDatum;
    double verkaufKurs, gewinn, prozent;
    size_t tage; /// Haltedauer in Handelstagen, bei offenen Positionen bis zum letzten Kurs
}

struct Ergebnis {
    size_t periode, trades, gewinner, verlierer; /// nur abgeschlossene Trades
    double gewinn = 0, summeProzent = 0; /// einfache Summen
    double gesamtProzent = 0; /// Erlös jeweils voll wieder angelegt
    double offenProzent; /// Buchgewinn der offenen Position; NaN, wenn keine offen ist
    double haltenProzent; /// zum Vergleich: am ersten möglichen Tag gekauft und gehalten
}

/// Je Zeitraum höchstens eine Position. Das Signal steht erst mit dem Schlusskurs fest,
/// gehandelt wird deshalb zum Schlusskurs des nächsten Handelstags.
Handel[] simulieren(const Kurs[] k, const Berechnung[] b) {
    Handel[] r;
    foreach (p, n; normPerioden) {
        Handel h;
        size_t kauf; // 0 = keine Position
        for (size_t i = handelsVorlauf; i + 1 < k.length; i++) {
            const x = b[i].norm[p]; // Vergleiche mit NaN sind falsch: kein Signal
            const naechster = k[i + 1];
            if (!kauf && x <= kaufSchwelle) {
                kauf = i + 1;
                h = Handel(n, naechster.datum, naechster.schluss);
            } else if (kauf && x >= verkaufSchwelle) {
                h.verkaufDatum = naechster.datum;
                h.verkaufKurs = naechster.schluss;
                h.gewinn = h.verkaufKurs - h.kaufKurs;
                h.prozent = (h.verkaufKurs / h.kaufKurs - 1) * 100;
                h.tage = i + 1 - kauf;
                r ~= h;
                kauf = 0;
            }
        }
        if (kauf) {
            h.tage = k.length - 1 - kauf;
            r ~= h;
        }
    }
    return r;
}

/// Eine Zeile je Zeitraum; leer, solange die Reihe für einen Handel zu kurz ist
Ergebnis[] summieren(const Kurs[] k, const Handel[] handel) {
    if (k.length < handelsVorlauf + 2) return null;
    Ergebnis[] r;
    const letzter = k[$ - 1].schluss;
    foreach (n; normPerioden) {
        auto e = Ergebnis(n);
        double faktor = 1;
        foreach (ref h; handel) {
            if (h.periode != n) continue;
            if (!h.verkaufDatum.length) {
                e.offenProzent = (letzter / h.kaufKurs - 1) * 100;
                continue;
            }
            e.trades++;
            if (h.gewinn > 0) e.gewinner++;
            else if (h.gewinn < 0) e.verlierer++;
            e.gewinn += h.gewinn;
            e.summeProzent += h.prozent;
            faktor *= h.verkaufKurs / h.kaufKurs;
        }
        e.gesamtProzent = (faktor - 1) * 100;
        e.haltenProzent = (letzter / k[handelsVorlauf + 1].schluss - 1) * 100;
        r ~= e;
    }
    return r;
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

/// Gleitender Durchschnitt; NaN, solange das Fenster nicht gefüllt ist
double[] sma(const Kurs[] k, size_t fenster) {
    auto r = new double[k.length];
    double summe = 0;
    foreach (i, e; k) {
        summe += e.schluss;
        if (i >= fenster) summe -= k[i - fenster].schluss;
        if (i + 1 >= fenster) r[i] = summe / fenster;
    }
    return r;
}

unittest {
    auto k = [Kurs("2025-01-01", 100), Kurs("2025-01-02", 50), Kurs("2025-01-03", 110)];
    assert(isClose(auswerten(k).rendite, 0.1));
    assert(isClose(auswerten(k).maxDrawdown, -0.5));
    assert(isClose(sma(k, 2)[1], 75.0));
}

/// Gleitendes Maximum (groesstes = true) oder Minimum in O(n)
double[] gleitExtrem(const Kurs[] k, size_t fenster, bool groesstes) {
    auto r = new double[k.length]; // mit NaN vorbelegt
    auto q = new size_t[k.length]; // Kandidaten, vorne steht das Extrem
    size_t a = 0, e = 0;
    foreach (i, x; k) {
        while (e > a && (groesstes ? k[q[e - 1]].schluss <= x.schluss : k[q[e - 1]].schluss >= x.schluss)) e--;
        q[e++] = i;
        if (q[a] + fenster <= i) a++;
        if (i + 1 >= fenster) r[i] = k[q[a]].schluss;
    }
    return r;
}

/// Gleitende Volatilität p. a. aus den letzten `fenster` Tagesrenditen (fenster >= 2)
double[] gleitVola(const Kurs[] k, size_t fenster) {
    auto r = new double[k.length];
    double summe = 0, quadrate = 0;
    double rendite(size_t i) { return log(k[i].schluss / k[i - 1].schluss); }
    foreach (i; 1 .. k.length) {
        const x = rendite(i);
        summe += x; quadrate += x * x;
        if (i > fenster) {
            const alt = rendite(i - fenster);
            summe -= alt; quadrate -= alt * alt;
        }
        if (i >= fenster)
            r[i] = sqrt(fmax(0.0, (quadrate - summe * summe / fenster) / (fenster - 1)) * 252);
    }
    return r;
}

/// Erster Kurs des Zeitraums = 100
double[] normiert(const Kurs[] k) {
    auto r = new double[k.length];
    foreach (i, x; k) r[i] = x.schluss / k[0].schluss * 100;
    return r;
}

unittest {
    auto k = [Kurs("2025-01-01", 4), Kurs("2025-01-02", 8), Kurs("2025-01-03", 6), Kurs("2025-01-06", 2)];
    assert(gleitExtrem(k, 2, true)[1 .. $] == [8.0, 8, 6]);
    assert(gleitExtrem(k, 2, false)[1 .. $] == [4.0, 6, 2]);
    assert(isClose(normiert(k)[1], 200.0));
    assert(isNaN(gleitVola(k, 2)[1]) && !isNaN(gleitVola(k, 2)[2]));
}
