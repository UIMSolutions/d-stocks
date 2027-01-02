/// Technische Sicherheitsdienste, die der Anwendungskern braucht
module uim.myapp.ports.services.sicherheit;
import uim.foundation.core.option : Option;

interface KennwortHasher {
    string hash(string kennwort);
    bool pruefen(string kennwort, string hash);
}

interface Geheimnisse {
    string zufall(size_t bytes); /// hexadezimal
    string fingerabdruck(string geheimnis); /// nur für lange Zufallswerte, nicht für Kennwörter
}

struct Sitzungsangabe { string name, sitzung; }

interface TokenDienst {
    string ausstellen(Sitzungsangabe s);
    Option!Sitzungsangabe pruefen(string token);
    void sperren(string token);
}
