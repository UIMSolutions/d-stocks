module uim.myapp.application.dtos.kurse;
import uim.myapp.domain.types.kennzahlen, uim.myapp.domain.types.kurs;

immutable indexSymbole = ["^GDAXI", "^STOXX50E", "^GSPC", "^IXIC"];
immutable size_t[] perioden = [5, 10, 20, 50, 100, 200]; /// Handelstage der Übersicht

struct Veraenderung { string symbol, datum; double kurs; double[] werte; }
struct Abruf { string symbol; size_t neu; string fehler; }
struct Stand { string symbol; double kurs = 0, aenderung = 0; string datum; }

struct Analyse {
    Kennzahlen kennzahlen;
    Kurs[] kurse;
    double[] mittel, max, min, vola, normiert, sma50, sma200;
}
