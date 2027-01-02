/// Kursquelle Yahoo Finance
module uim.myapp.infrastructure.clients.yahoo;
import std.conv : to;
import std.datetime;
import vibe.data.json, vibe.http.client, vibe.textfilter.urlencode;
import uim.myapp.domain.exceptions.fehler, uim.myapp.domain.types.kurs;
import uim.myapp.ports.gateways.kurs_quelle;

final class Yahoo : KursQuelle {
    Kurs[] holen(string symbol, string von) {
        try return vonYahoo(symbol, von);
        catch (Fachfehler e) throw e;
        catch (Exception e) throw new Quellenfehler("Yahoo-Antwort nicht lesbar: " ~ e.msg);
    }
}

private Kurs[] vonYahoo(string symbol, string von) {
    Kurs[] r;
    const ab = SysTime(Date.fromISOExtString(von), UTC()).toUnixTime;
    requestHTTP("https://query1.finance.yahoo.com/v8/finance/chart/" ~ urlEncode(symbol) ~
        "?period1=" ~ ab.to!string ~ "&period2=" ~ Clock.currTime.toUnixTime.to!string ~ "&interval=1d",
        (scope req) { req.headers["User-Agent"] = "Mozilla/5.0"; },
        (scope res) {
            if (res.statusCode != 200) {
                res.dropBody();
                throw new Quellenfehler("Yahoo antwortet mit Status " ~ res.statusCode.to!string);
            }
            auto e = res.readJson()["chart"]["result"][0];
            auto zeit = e["timestamp"];
            auto werte = e["indicators"]["adjclose"][0]["adjclose"]; // splitt-/dividendenbereinigt
            foreach (i; 0 .. zeit.length) {
                if (werte[i].type == Json.Type.null_) continue;
                auto tag = SysTime.fromUnixTime(zeit[i].get!long, UTC()).toISOExtString[0 .. 10];
                r ~= Kurs(tag, werte[i].to!double);
            }
        });
    return r;
}
