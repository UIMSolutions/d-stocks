/// Kennwörter mit scrypt und Zufallswerte, beides aus OpenSSL (von vibe.d ohnehin gebunden)
module uim.myapp.infrastructure.security.krypto;
import std.conv : to;
import std.digest : LetterCase, secureEqual, toHexString;
import std.digest.sha : sha256Of;
import std.exception : enforce;
import std.format : format;
import std.string : split;
import vibe.core.concurrency : async;
import vibe.core.sync : LocalTaskSemaphore;
import uim.myapp.ports.services.sicherheit;

private extern (C) nothrow @nogc {
    int EVP_PBE_scrypt(const char* pass, size_t passlen, const ubyte* salt, size_t saltlen,
        ulong n, ulong r, ulong p, ulong maxmem, ubyte* key, size_t keylen);
    int RAND_bytes(ubyte* puffer, int anzahl);
}

private enum logN = 15, blockgroesse = 8, parallel = 1; // rund 32 MB je Berechnung

ubyte[] zufallsBytes(size_t n) {
    auto b = new ubyte[n];
    enforce(RAND_bytes(b.ptr, cast(int) n) == 1, "Kein sicherer Zufall verfügbar");
    return b;
}

private string scrypt(string kennwort, string salz, uint n, uint r, uint p) {
    enforce(n >= 1 && n <= 20, "Ungültiger Kennwort-Hash");
    ubyte[32] k;
    enforce(EVP_PBE_scrypt(kennwort.ptr, kennwort.length, cast(const ubyte*) salz.ptr, salz.length,
        1UL << n, r, p, 256UL << 20, k.ptr, k.length) == 1, "Kennwort konnte nicht berechnet werden");
    return k.toHexString!(LetterCase.lower).idup;
}

/// Format: scrypt$log2(N)$r$p$Salz$Hash
final class ScryptHasher : KennwortHasher {
    private LocalTaskSemaphore plaetze;
    this() { plaetze = new LocalTaskSemaphore(2); } // begrenzt Speicher und Last bei vielen Anmeldungen

    string hash(string kennwort) {
        const salz = zufallsBytes(16).toHexString!(LetterCase.lower);
        return format("scrypt$%s$%s$%s$%s$%s", logN, blockgroesse, parallel, salz,
            rechne(kennwort, salz, logN, blockgroesse, parallel));
    }
    bool pruefen(string kennwort, string hash) {
        auto t = hash.split("$");
        if (t.length != 6 || t[0] != "scrypt") return false;
        return secureEqual(rechne(kennwort, t[4], t[1].to!uint, t[2].to!uint, t[3].to!uint), t[5]);
    }
    /// Im Arbeitsthread, damit andere Anfragen währenddessen weiterlaufen
    private string rechne(string kennwort, string salz, uint n, uint r, uint p) {
        plaetze.lock();
        scope (exit) plaetze.unlock();
        return async(&scrypt, kennwort, salz, n, r, p).getResult();
    }
}

final class OpensslGeheimnisse : Geheimnisse {
    string zufall(size_t bytes) { return zufallsBytes(bytes).toHexString!(LetterCase.lower); }
    string fingerabdruck(string g) { return sha256Of(g).toHexString!(LetterCase.lower).idup; }
}
