/// Fachliche Fehler; die Präsentation ordnet ihnen HTTP-Status zu
module uim.myapp.domain.exceptions.fehler;

abstract class Fachfehler : Exception { this(string m) { super(m); } }
class Eingabefehler : Fachfehler { this(string m) { super(m); } }
class NichtGefunden : Fachfehler { this(string m) { super(m); } }
class Anmeldefehler : Fachfehler { this(string m) { super(m); } }
class ZuVieleVersuche : Fachfehler {
    this() { super("Zu viele Fehlversuche. Bitte später erneut versuchen."); }
}
/// Eine fremde Schnittstelle (Kursquelle) hat nicht wie erwartet geantwortet
class Quellenfehler : Fachfehler { this(string m) { super(m); } }
