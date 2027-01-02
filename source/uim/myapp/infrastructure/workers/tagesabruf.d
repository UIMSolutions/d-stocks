module uim.myapp.infrastructure.workers.tagesabruf;
import vibe.core.core : runTask, sleep;
import vibe.core.log;
import core.time : hours;
import uim.myapp.ports.usecases.kurse;

/// Aktualisiert beim Start und danach alle 24 Stunden
void starteTagesabruf(KursPflege pflege) {
    runTask((KursPflege p) nothrow {
        while (true) {
            try {
                foreach (a; p.alleAbrufen())
                    if (a.fehler.length) logWarn("Abruf %s fehlgeschlagen: %s", a.symbol, a.fehler);
            } catch (Exception e) logError("Tagesabruf fehlgeschlagen: %s", e.msg);
            try sleep(24.hours);
            catch (Exception e) return; // Programmende
        }
    }, pflege);
}
