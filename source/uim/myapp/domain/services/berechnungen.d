/// Werte je Handelstag, die gespeichert werden
module uim.myapp.domain.services.berechnungen;
import uim.myapp.domain.services.kennzahlen : gleitExtrem;
import uim.myapp.domain.types.berechnung, uim.myapp.domain.types.kurs;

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

