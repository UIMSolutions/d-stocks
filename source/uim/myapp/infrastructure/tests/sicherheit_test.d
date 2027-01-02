module uim.myapp.infrastructure.tests.sicherheit_test;
version (unittest):
import core.time : hours;
import std.array : split;
import std.base64 : Base64URLNoPadding;
import std.string : representation;
import uim.foundation.core.clock : SystemClock;
import vibe.core.core : exitEventLoop, runEventLoop, runTask;
import uim.myapp.infrastructure.security.jwt, uim.myapp.infrastructure.security.krypto, uim.myapp.ports.services.sicherheit;

unittest { // gefälschte Token
    auto j = new JwtDienst(new SystemClock, 1.hours);
    const t = j.ausstellen(Sitzungsangabe("eva", "s1"));
    assert(j.pruefen(t).get == Sitzungsangabe("eva", "s1"));
    auto teile = t.split(".");
    const inhalt = Base64URLNoPadding.encode(`{"sub":"admin","sid":"s1","exp":99999999999}`.representation).idup;
    const ohne = Base64URLNoPadding.encode(`{"alg":"none"}`.representation).idup;
    foreach (x; ["", "..", "a.b", teile[0] ~ "." ~ inhalt ~ "." ~ teile[2], ohne ~ "." ~ inhalt ~ ".",
            teile[0] ~ "." ~ teile[1] ~ "."])
        assert(!j.pruefen(x).hasValue, x);
    assert(!new JwtDienst(new SystemClock, 1.hours).pruefen(t).hasValue);
}

unittest { // scrypt rechnet im Arbeitsthread und braucht die Ereignisschleife
    bool ok;
    runTask(() nothrow {
        try {
            auto h = new ScryptHasher;
            const a = h.hash("geheimes Kennwort"), b = h.hash("geheimes Kennwort");
            ok = a != b && h.pruefen("geheimes Kennwort", a) && !h.pruefen("geheimes kennwort", a)
                && !h.pruefen("", a) && !h.pruefen("x", "") && !h.pruefen("x", "md5$1$2$3$4$5");
        } catch (Exception e) ok = false;
        exitEventLoop();
    });
    runEventLoop();
    assert(ok);
    assert(new OpensslGeheimnisse().zufall(16).length == 32);
}
