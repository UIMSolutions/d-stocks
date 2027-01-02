/// Kennzahlen und gleitende Reihen, ohne Abhängigkeit zu Web oder Datenbank
module uim.myapp.domain.services.kennzahlen;
import std.datetime.date : Date;
import std.math;
import uim.myapp.domain.types.kennzahlen, uim.myapp.domain.types.kurs;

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

