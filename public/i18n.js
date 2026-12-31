// Deutscher Text ist der Schlüssel; Reihenfolge je Zeile: en, es, ja, fr, tr
const SPRACHEN = ['de', 'en', 'es', 'ja', 'fr', 'tr', 'no', 'nl', 'fi', 'it'];
const W = `Kursauswertung|Price analysis|Análisis de cotizaciones|株価分析|Analyse des cours|Fiyat analizi
Auswerten|Analyse|Analizar|分析|Analyser|Analiz et
Kurse abrufen|Fetch prices|Obtener cotizaciones|株価を取得|Récupérer les cours|Fiyatları getir
Merken|Add to watchlist|Seguir|ウォッチ登録|Suivre|İzlemeye al
Kurs speichern|Save price|Guardar cotización|株価を保存|Enregistrer le cours|Fiyatı kaydet
Kurs löschen|Delete price|Eliminar cotización|株価を削除|Supprimer le cours|Fiyatı sil
Jahresrenditen (%)|Annual returns (%)|Rendimientos anuales (%)|年間収益率 (%)|Rendements annuels (%)|Yıllık getiriler (%)
Tagesrenditen (Anzahl Tage)|Daily returns (number of days)|Rendimientos diarios (número de días)|日次収益率（日数）|Rendements quotidiens (nombre de jours)|Günlük getiriler (gün sayısı)
Vergleich (Start = 100)|Comparison (start = 100)|Comparación (inicio = 100)|比較（開始 = 100）|Comparaison (début = 100)|Karşılaştırma (başlangıç = 100)
Gleitender Mittelwert, Maximum und Minimum|Moving average, maximum and minimum|Media, máximo y mínimo móviles|移動平均・最大・最小|Moyenne, maximum et minimum mobiles|Hareketli ortalama, maksimum ve minimum
Gleitende Volatilität p. a. (%)|Rolling volatility p.a. (%)|Volatilidad móvil anual (%)|移動ボラティリティ（年率 %）|Volatilité glissante annuelle (%)|Hareketli yıllık oynaklık (%)
Original und normiert (letzte 30 Tage)|Original and normalised (last 30 days)|Original y normalizado (últimos 30 días)|元の値と正規化値（直近30日）|Original et normalisé (30 derniers jours)|Özgün ve normalize (son 30 gün)
Alle als CSV|Export all as CSV|Exportar todo a CSV|すべてCSV出力|Tout exporter en CSV|Tümünü CSV aktar
Datum|Date|Fecha|日付|Date|Tarih
Schlusskurs|Close|Cierre|終値|Clôture|Kapanış
Normiert (Start = 100)|Normalised (start = 100)|Normalizado (inicio = 100)|正規化（開始 = 100）|Normalisé (début = 100)|Normalize (başlangıç = 100)
Hilfe|Help|Ayuda|ヘルプ|Aide|Yardım
Info|About|Acerca de|情報|À propos|Hakkında
Schließen|Close window|Cerrar|閉じる|Fermer|Kapat
Lädt …|Loading …|Cargando …|読み込み中 …|Chargement …|Yükleniyor …
Rendite|Return|Rendimiento|収益率|Rendement|Getiri
Rendite p. a.|Return p.a.|Rendimiento anual|年率収益率|Rendement annuel|Yıllık getiri
Volatilität p. a.|Volatility p.a.|Volatilidad anual|年率ボラティリティ|Volatilité annuelle|Yıllık oynaklık
Volatilität|Volatility|Volatilidad|ボラティリティ|Volatilité|Oynaklık
Hoch|High|Máximo|高値|Plus haut|En yüksek
Tief|Low|Mínimo|安値|Plus bas|En düşük
Mittelwert|Average|Media|平均|Moyenne|Ortalama
Maximum|Maximum|Máximo|最大|Maximum|Maksimum
Minimum|Minimum|Mínimo|最小|Minimum|Minimum
Tage|Days|Días|日数|Jours|Gün
Stand|As of|A fecha de|基準日|Au|Tarih
Entfernen|Remove|Quitar|解除|Retirer|Kaldır
noch keine Kurse|no prices yet|sin cotizaciones|データなし|pas encore de cours|henüz veri yok
Symbol, z. B. SAP.DE|Symbol, e.g. SAP.DE|Símbolo, p. ej. SAP.DE|銘柄コード（例: SAP.DE）|Symbole, p. ex. SAP.DE|Sembol, örn. SAP.DE
Vergleich, z. B. ^GDAXI|Compare, e.g. ^GDAXI|Comparar, p. ej. ^GDAXI|比較対象（例: ^GDAXI）|Comparer, p. ex. ^GDAXI|Karşılaştır, örn. ^GDAXI
Symbol eingeben und „Kurse abrufen“ wählen oder eine CSV-Datei importieren.|Enter a symbol and fetch prices, or import a CSV file.|Introduzca un símbolo y obtenga las cotizaciones, o importe un CSV.|銘柄コードを入力して株価を取得するか、CSVを読み込みます。|Saisissez un symbole et récupérez les cours, ou importez un CSV.|Bir sembol girip fiyatları getirin veya CSV içe aktarın.
Zeitraum und Fenster (Handelstage) festlegen, dann „Auswerten“.|Set period and window (trading days), then analyse.|Elija periodo y ventana (días de negociación) y analice.|期間と窓幅（営業日）を指定して分析します。|Choisissez la période et la fenêtre (jours de bourse), puis analysez.|Dönemi ve pencereyi (işlem günü) seçip analiz edin.
Einzelne Werte lassen sich mit Datum und Schlusskurs speichern oder löschen.|Single values can be saved or deleted by date and close.|Se pueden guardar o eliminar valores por fecha y cierre.|日付と終値を指定して個別に保存・削除できます。|Des valeurs isolées peuvent être enregistrées ou supprimées.|Tek değerler tarih ve kapanışla kaydedilip silinebilir.
Schnittstellen: REST unter /api, OData unter /odata, MCP unter /mcp.|Interfaces: REST at /api, OData at /odata, MCP at /mcp.|Interfaces: REST en /api, OData en /odata, MCP en /mcp.|API: REST は /api、OData は /odata、MCP は /mcp。|Interfaces : REST sur /api, OData sur /odata, MCP sur /mcp.|Arayüzler: REST /api, OData /odata, MCP /mcp.
Version 1.0, erstellt mit D und vibe.d. Keine Anlageberatung.|Version 1.0, built with D and vibe.d. Not investment advice.|Versión 1.0, hecho con D y vibe.d. No es asesoramiento de inversión.|バージョン1.0（D・vibe.d製）。投資助言ではありません。|Version 1.0, réalisé avec D et vibe.d. Pas un conseil en investissement.|Sürüm 1.0, D ve vibe.d ile yapıldı. Yatırım tavsiyesi değildir.
Gestiegen und gefallen (Handelstage)|Risers and fallers (trading days)|Subidas y bajadas (días de negociación)|値上がり・値下がり（営業日）|Hausses et baisses (jours de bourse)|Yükselenler ve düşenler (işlem günü)
Symbole, z. B. SAP.DE, BMW.DE, AAPL|Symbols, e.g. SAP.DE, BMW.DE, AAPL|Símbolos, p. ej. SAP.DE, BMW.DE, AAPL|銘柄コード（例: SAP.DE, BMW.DE, AAPL）|Symboles, p. ex. SAP.DE, BMW.DE, AAPL|Semboller, örn. SAP.DE, BMW.DE, AAPL
Liste übernehmen und abrufen|Add list and fetch|Añadir lista y obtener|リストを追加して取得|Ajouter la liste et récupérer|Listeyi ekle ve getir
Alle aktualisieren|Update all|Actualizar todo|すべて更新|Tout actualiser|Tümünü güncelle
Aktie|Stock|Acción|銘柄|Action|Hisse
Abruf fehlgeschlagen|Fetch failed|Error al obtener|取得に失敗しました|Échec de la récupération|Getirme başarısız`;
const W2 = `Kursanalyse|Koersanalyse|Kurssianalyysi|Analisi delle quotazioni
Analyser|Analyseren|Analysoi|Analizza
Hent kurser|Koersen ophalen|Hae kurssit|Scarica quotazioni
Følg|Volgen|Seuraa|Segui
Lagre kurs|Koers opslaan|Tallenna kurssi|Salva quotazione
Slett kurs|Koers verwijderen|Poista kurssi|Elimina quotazione
Årlig avkastning (%)|Jaarrendementen (%)|Vuosituotot (%)|Rendimenti annui (%)
Daglig avkastning (antall dager)|Dagrendementen (aantal dagen)|Päivätuotot (päivien määrä)|Rendimenti giornalieri (numero di giorni)
Sammenligning (start = 100)|Vergelijking (start = 100)|Vertailu (alku = 100)|Confronto (inizio = 100)
Glidende snitt, maksimum og minimum|Voortschrijdend gemiddelde, maximum en minimum|Liukuva keskiarvo, maksimi ja minimi|Media, massimo e minimo mobili
Glidende volatilitet p.a. (%)|Voortschrijdende volatiliteit p.j. (%)|Liukuva volatiliteetti p.a. (%)|Volatilità mobile annua (%)
Original og normalisert (siste 30 dager)|Origineel en genormaliseerd (laatste 30 dagen)|Alkuperäinen ja normalisoitu (30 viime päivää)|Originale e normalizzato (ultimi 30 giorni)
Eksporter alt som CSV|Alles als CSV exporteren|Vie kaikki CSV:nä|Esporta tutto in CSV
Dato|Datum|Päivämäärä|Data
Sluttkurs|Slotkoers|Päätöskurssi|Chiusura
Normalisert (start = 100)|Genormaliseerd (start = 100)|Normalisoitu (alku = 100)|Normalizzato (inizio = 100)
Hjelp|Help|Ohje|Aiuto
Om|Info|Tietoja|Informazioni
Lukk|Sluiten|Sulje|Chiudi
Laster …|Laden …|Ladataan …|Caricamento …
Avkastning|Rendement|Tuotto|Rendimento
Avkastning p.a.|Rendement p.j.|Tuotto p.a.|Rendimento annuo
Volatilitet p.a.|Volatiliteit p.j.|Volatiliteetti p.a.|Volatilità annua
Volatilitet|Volatiliteit|Volatiliteetti|Volatilità
Høy|Hoogste|Ylin|Massimo
Lav|Laagste|Alin|Minimo
Gjennomsnitt|Gemiddelde|Keskiarvo|Media
Maksimum|Maximum|Maksimi|Massimo
Minimum|Minimum|Minimi|Minimo
Dager|Dagen|Päivät|Giorni
Per|Per|Tilanne|Al
Fjern|Verwijderen|Poista|Rimuovi
ingen kurser ennå|nog geen koersen|ei vielä kursseja|ancora nessuna quotazione
Symbol, f.eks. SAP.DE|Symbool, bv. SAP.DE|Tunnus, esim. SAP.DE|Simbolo, es. SAP.DE
Sammenlign, f.eks. ^GDAXI|Vergelijk, bv. ^GDAXI|Vertaa, esim. ^GDAXI|Confronta, es. ^GDAXI
Skriv inn et symbol og hent kurser, eller importer en CSV-fil.|Voer een symbool in en haal koersen op, of importeer een CSV-bestand.|Anna tunnus ja hae kurssit tai tuo CSV-tiedosto.|Inserisci un simbolo e scarica le quotazioni, o importa un file CSV.
Velg periode og vindu (handelsdager), og analyser.|Kies periode en venster (handelsdagen) en analyseer.|Valitse jakso ja ikkuna (kaupankäyntipäivät) ja analysoi.|Scegli periodo e finestra (giorni di borsa), poi analizza.
Enkeltverdier kan lagres eller slettes med dato og sluttkurs.|Losse waarden kunnen met datum en slotkoers worden opgeslagen of verwijderd.|Yksittäisiä arvoja voi tallentaa tai poistaa päivämäärän ja päätöskurssin avulla.|I singoli valori si salvano o eliminano con data e chiusura.
Grensesnitt: REST under /api, OData under /odata, MCP under /mcp.|Interfaces: REST op /api, OData op /odata, MCP op /mcp.|Rajapinnat: REST /api, OData /odata, MCP /mcp.|Interfacce: REST su /api, OData su /odata, MCP su /mcp.
Versjon 1.0, laget med D og vibe.d. Ikke investeringsråd.|Versie 1.0, gemaakt met D en vibe.d. Geen beleggingsadvies.|Versio 1.0, tehty D:llä ja vibe.d:llä. Ei sijoitusneuvontaa.|Versione 1.0, realizzata con D e vibe.d. Non è consulenza finanziaria.
Steget og falt (handelsdager)|Gestegen en gedaald (handelsdagen)|Nousseet ja laskeneet (kaupankäyntipäivät)|Rialzi e ribassi (giorni di borsa)
Symboler, f.eks. SAP.DE, BMW.DE, AAPL|Symbolen, bv. SAP.DE, BMW.DE, AAPL|Tunnukset, esim. SAP.DE, BMW.DE, AAPL|Simboli, es. SAP.DE, BMW.DE, AAPL
Legg til liste og hent|Lijst toevoegen en ophalen|Lisää luettelo ja hae|Aggiungi elenco e scarica
Oppdater alle|Alles bijwerken|Päivitä kaikki|Aggiorna tutto
Aksje|Aandeel|Osake|Azione
Henting mislyktes|Ophalen mislukt|Haku epäonnistui|Download non riuscito`.split('\n');
const WORTE = new Map(W.split('\n').map((z, i) => { const [k, ...v] = z.split('|'); return [k, [...v, ...W2[i].split('|')]]; }));
let sprache = 'de';
try { sprache = localStorage.getItem('sprache') || 'de'; } catch {}
const t = s => WORTE.get(s)?.[SPRACHEN.indexOf(sprache) - 1] ?? s;

function uebersetze() {
  document.documentElement.lang = sprache;
  document.title = t('Kursauswertung');
  const lauf = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let n; (n = lauf.nextNode());) {
    const s = n.textContent.trim();
    if (WORTE.has(s)) n.textContent = t(s);
  }
  document.querySelectorAll('[placeholder]').forEach(e => e.placeholder = t(e.placeholder));
  const wahl = document.getElementById('sprache');
  wahl.value = sprache;
  wahl.onchange = () => {
    try { localStorage.setItem('sprache', wahl.value); } catch {}
    location.reload();
  };
}
