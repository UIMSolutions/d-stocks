module uim.myapp.domain.types.berechnung;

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

