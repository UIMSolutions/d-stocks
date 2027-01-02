module uim.myapp.persistence.storages.datei;
import std.file : rename, setAttributes, write;

/// Ersetzt eine Datei in einem Schritt; geheime Dateien sind nur für den Eigentümer lesbar
void ersetzeDatei(string pfad, string inhalt, bool geheim = false) {
    const tmp = pfad ~ ".tmp";
    write(tmp, "");
    version (Posix) if (geheim) setAttributes(tmp, 384); // 0600
    write(tmp, inhalt);
    rename(tmp, pfad);
}
