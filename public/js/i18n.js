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
// Neuere Texte: en|es|ja|fr|tr|no|nl|fi|it
const W3 = `Übersicht|Overview|Resumen|概要|Aperçu|Genel bakış|Oversikt|Overzicht|Yleiskatsaus|Panoramica
Analyse|Analysis|Análisis|分析|Analyse|Analiz|Analyse|Analyse|Analyysi|Analisi
Vergleich|Comparison|Comparación|比較|Comparaison|Karşılaştırma|Sammenligning|Vergelijking|Vertailu|Confronto
Vergleichen|Compare|Comparar|比較する|Comparer|Karşılaştır|Sammenlign|Vergelijken|Vertaa|Confronta
Kurse|Prices|Cotizaciones|株価|Cours|Fiyatlar|Kurser|Koersen|Kurssit|Quotazioni
Watchlist|Watchlist|Seguimiento|ウォッチリスト|Liste de suivi|İzleme listesi|Følgeliste|Volglijst|Seurantalista|Watchlist
Symbol|Symbol|Símbolo|銘柄コード|Symbole|Sembol|Symbol|Symbool|Tunnus|Simbolo
Von|From|Desde|開始日|Du|Başlangıç|Fra|Van|Alkaen|Dal
Bis|To|Hasta|終了日|Au|Bitiş|Til|Tot|Päättyen|Al
Fenster (Handelstage)|Window (trading days)|Ventana (días de negociación)|窓幅（営業日）|Fenêtre (jours de bourse)|Pencere (işlem günü)|Vindu (handelsdager)|Venster (handelsdagen)|Ikkuna (kaupankäyntipäivät)|Finestra (giorni di borsa)
Veränderung|Change|Variación|変化率|Variation|Değişim|Endring|Verandering|Muutos|Variazione
Aktien aufnehmen|Add stocks|Añadir acciones|銘柄を追加|Ajouter des actions|Hisse ekle|Legg til aksjer|Aandelen toevoegen|Lisää osakkeita|Aggiungi azioni
Die Watchlist ist noch leer.|The watchlist is still empty.|La lista de seguimiento está vacía.|ウォッチリストは空です。|La liste de suivi est encore vide.|İzleme listesi henüz boş.|Følgelisten er tom.|De volglijst is nog leeg.|Seurantalista on vielä tyhjä.|La watchlist è ancora vuota.
Anzeigen|Show|Mostrar|表示|Afficher|Göster|Vis|Tonen|Näytä|Mostra
Einzelner Kurs|Single price|Cotización individual|個別の株価|Cours isolé|Tek fiyat|Enkeltkurs|Losse koers|Yksittäinen kurssi|Singola quotazione
CSV importieren|Import CSV|Importar CSV|CSVを読み込む|Importer un CSV|CSV içe aktar|Importer CSV|CSV importeren|Tuo CSV|Importa CSV
CSV-Datei|CSV file|Archivo CSV|CSVファイル|Fichier CSV|CSV dosyası|CSV-fil|CSV-bestand|CSV-tiedosto|File CSV
Importieren|Import|Importar|読み込む|Importer|İçe aktar|Importer|Importeren|Tuo|Importa
Letzte 30 Kurse|Last 30 prices|Últimas 30 cotizaciones|直近30件の株価|30 derniers cours|Son 30 fiyat|Siste 30 kurser|Laatste 30 koersen|Viimeiset 30 kurssia|Ultime 30 quotazioni
Neue Kurse|New prices|Cotizaciones nuevas|新しい株価|Nouveaux cours|Yeni fiyatlar|Nye kurser|Nieuwe koersen|Uudet kurssit|Nuove quotazioni
Importierte Kurse|Imported prices|Cotizaciones importadas|読み込んだ株価|Cours importés|İçe aktarılan fiyatlar|Importerte kurser|Geïmporteerde koersen|Tuodut kurssit|Quotazioni importate
Kurse aktualisiert|Prices updated|Cotizaciones actualizadas|株価を更新しました|Cours actualisés|Fiyatlar güncellendi|Kurser oppdatert|Koersen bijgewerkt|Kurssit päivitetty|Quotazioni aggiornate
Gespeichert|Saved|Guardado|保存しました|Enregistré|Kaydedildi|Lagret|Opgeslagen|Tallennettu|Salvato
Gelöscht|Deleted|Eliminado|削除しました|Supprimé|Silindi|Slettet|Verwijderd|Poistettu|Eliminato
Löschen|Delete|Eliminar|削除|Supprimer|Sil|Slett|Verwijderen|Poista|Elimina
Wirklich löschen?|Really delete?|¿Eliminar de verdad?|本当に削除しますか？|Vraiment supprimer ?|Gerçekten silinsin mi?|Vil du virkelig slette?|Echt verwijderen?|Poistetaanko varmasti?|Eliminare davvero?
Fehler|Error|Error|エラー|Erreur|Hata|Feil|Fout|Virhe|Errore
Interner Fehler|Internal error|Error interno|内部エラー|Erreur interne|İç hata|Intern feil|Interne fout|Sisäinen virhe|Errore interno
Server nicht erreichbar|Server not reachable|Servidor no disponible|サーバーに接続できません|Serveur injoignable|Sunucuya ulaşılamıyor|Serveren er ikke tilgjengelig|Server niet bereikbaar|Palvelimeen ei saada yhteyttä|Server non raggiungibile
Anmelden|Sign in|Iniciar sesión|ログイン|Se connecter|Oturum aç|Logg inn|Aanmelden|Kirjaudu sisään|Accedi
Abmelden|Sign out|Cerrar sesión|ログアウト|Se déconnecter|Oturumu kapat|Logg ut|Afmelden|Kirjaudu ulos|Esci
Konto|Account|Cuenta|アカウント|Compte|Hesap|Konto|Account|Tili|Account
Benutzer|Users|Usuarios|ユーザー|Utilisateurs|Kullanıcı|Brukere|Gebruikers|Käyttäjät|Utenti
Administrator|Administrator|Administrador|管理者|Administrateur|Yönetici|Administrator|Beheerder|Ylläpitäjä|Amministratore
Neuer Benutzer|New user|Nuevo usuario|新規ユーザー|Nouvel utilisateur|Yeni kullanıcı|Ny bruker|Nieuwe gebruiker|Uusi käyttäjä|Nuovo utente
Benutzername|User name|Nombre de usuario|ユーザー名|Nom d'utilisateur|Kullanıcı adı|Brukernavn|Gebruikersnaam|Käyttäjätunnus|Nome utente
Kennwort|Password|Contraseña|パスワード|Mot de passe|Parola|Passord|Wachtwoord|Salasana|Password
Neues Kennwort|New password|Nueva contraseña|新しいパスワード|Nouveau mot de passe|Yeni parola|Nytt passord|Nieuw wachtwoord|Uusi salasana|Nuova password
Bisheriges Kennwort|Current password|Contraseña actual|現在のパスワード|Mot de passe actuel|Mevcut parola|Nåværende passord|Huidig wachtwoord|Nykyinen salasana|Password attuale
Kennwort ändern|Change password|Cambiar contraseña|パスワードを変更|Changer le mot de passe|Parolayı değiştir|Endre passord|Wachtwoord wijzigen|Vaihda salasana|Cambia password
Kennwort: 10 bis 200 Zeichen|Password: 10 to 200 characters|Contraseña: de 10 a 200 caracteres|パスワード: 10～200文字|Mot de passe : 10 à 200 caractères|Parola: 10-200 karakter|Passord: 10 til 200 tegn|Wachtwoord: 10 tot 200 tekens|Salasana: 10–200 merkkiä|Password: da 10 a 200 caratteri
Rolle|Role|Rol|役割|Rôle|Rol|Rolle|Rol|Rooli|Ruolo
Status|Status|Estado|状態|Statut|Durum|Status|Status|Tila|Stato
Erstellt|Created|Creado|作成日|Créé|Oluşturuldu|Opprettet|Aangemaakt|Luotu|Creato
Anlegen|Create|Crear|作成|Créer|Oluştur|Opprett|Aanmaken|Luo|Crea
Setzen|Set|Establecer|設定|Définir|Ayarla|Angi|Instellen|Aseta|Imposta
Aktiv|Active|Activo|有効|Actif|Etkin|Aktiv|Actief|Aktiivinen|Attivo
Gesperrt|Blocked|Bloqueado|停止中|Bloqué|Engelli|Sperret|Geblokkeerd|Estetty|Bloccato
Sperren|Block|Bloquear|停止する|Bloquer|Engelle|Sperr|Blokkeren|Estä|Blocca
Entsperren|Unblock|Desbloquear|再開する|Débloquer|Engeli kaldır|Opphev sperre|Deblokkeren|Poista esto|Sblocca
API-Schlüssel|API key|Clave de API|APIキー|Clé API|API anahtarı|API-nøkkel|API-sleutel|API-avain|Chiave API
Für REST, OData und MCP. Der Schlüssel hat dieselben Rechte an den Kursen wie das Konto.|For REST, OData and MCP. The key has the same rights to the prices as the account.|Para REST, OData y MCP. La clave tiene los mismos derechos sobre las cotizaciones que la cuenta.|REST・OData・MCP用です。株価に対してアカウントと同じ権限を持ちます。|Pour REST, OData et MCP. La clé a les mêmes droits sur les cours que le compte.|REST, OData ve MCP için. Anahtar, fiyatlar üzerinde hesapla aynı haklara sahiptir.|For REST, OData og MCP. Nøkkelen har samme rettigheter til kursene som kontoen.|Voor REST, OData en MCP. De sleutel heeft dezelfde rechten op de koersen als het account.|REST-, OData- ja MCP-käyttöön. Avaimella on samat oikeudet kursseihin kuin tilillä.|Per REST, OData e MCP. La chiave ha gli stessi diritti sulle quotazioni dell'account.
Der Schlüssel wird nur einmal angezeigt.|The key is shown only once.|La clave solo se muestra una vez.|キーは一度だけ表示されます。|La clé n'est affichée qu'une seule fois.|Anahtar yalnızca bir kez gösterilir.|Nøkkelen vises bare én gang.|De sleutel wordt maar één keer getoond.|Avain näytetään vain kerran.|La chiave viene mostrata una sola volta.
Schlüssel erzeugen|Create key|Crear clave|キーを作成|Créer une clé|Anahtar oluştur|Opprett nøkkel|Sleutel maken|Luo avain|Crea chiave
Schlüssel ersetzen|Replace key|Sustituir clave|キーを更新|Remplacer la clé|Anahtarı değiştir|Erstatt nøkkel|Sleutel vervangen|Korvaa avain|Sostituisci chiave
Der bisherige Schlüssel wird ungültig. Fortfahren?|The current key will stop working. Continue?|La clave actual dejará de funcionar. ¿Continuar?|現在のキーは無効になります。続けますか？|La clé actuelle ne sera plus valable. Continuer ?|Mevcut anahtar geçersiz olacak. Devam edilsin mi?|Den nåværende nøkkelen blir ugyldig. Fortsette?|De huidige sleutel wordt ongeldig. Doorgaan?|Nykyinen avain lakkaa toimimasta. Jatketaanko?|La chiave attuale non sarà più valida. Continuare?
Benutzername oder Kennwort falsch|Wrong user name or password|Usuario o contraseña incorrectos|ユーザー名またはパスワードが違います|Nom d'utilisateur ou mot de passe incorrect|Kullanıcı adı veya parola yanlış|Feil brukernavn eller passord|Onjuiste gebruikersnaam of wachtwoord|Väärä käyttäjätunnus tai salasana|Nome utente o password errati
Bisheriges Kennwort falsch|Current password is wrong|La contraseña actual es incorrecta|現在のパスワードが違います|Mot de passe actuel incorrect|Mevcut parola yanlış|Nåværende passord er feil|Huidig wachtwoord is onjuist|Nykyinen salasana on väärä|Password attuale errata
Zu viele Fehlversuche. Bitte später erneut versuchen.|Too many failed attempts. Please try again later.|Demasiados intentos fallidos. Inténtelo más tarde.|失敗回数が多すぎます。後でもう一度お試しください。|Trop de tentatives échouées. Réessayez plus tard.|Çok fazla başarısız deneme. Lütfen daha sonra tekrar deneyin.|For mange mislykkede forsøk. Prøv igjen senere.|Te veel mislukte pogingen. Probeer het later opnieuw.|Liian monta epäonnistunutta yritystä. Yritä myöhemmin uudelleen.|Troppi tentativi falliti. Riprova più tardi.
Diesen Benutzer gibt es schon|This user already exists|Este usuario ya existe|このユーザーは既に存在します|Cet utilisateur existe déjà|Bu kullanıcı zaten var|Brukeren finnes allerede|Deze gebruiker bestaat al|Käyttäjä on jo olemassa|Questo utente esiste già
Benutzername: 2 bis 40 Zeichen aus a-z, 0-9, Punkt, Unterstrich und Minus|User name: 2 to 40 characters from a-z, 0-9, dot, underscore and hyphen|Usuario: de 2 a 40 caracteres de a-z, 0-9, punto, guion bajo y guion|ユーザー名: a-z、0-9、ドット、下線、ハイフンの2～40文字|Nom d'utilisateur : 2 à 40 caractères parmi a-z, 0-9, point, tiret bas et tiret|Kullanıcı adı: a-z, 0-9, nokta, alt çizgi ve tireden 2-40 karakter|Brukernavn: 2 til 40 tegn fra a-z, 0-9, punktum, understrek og bindestrek|Gebruikersnaam: 2 tot 40 tekens uit a-z, 0-9, punt, underscore en streepje|Käyttäjätunnus: 2–40 merkkiä (a-z, 0-9, piste, alaviiva, yhdysmerkki)|Nome utente: da 2 a 40 caratteri tra a-z, 0-9, punto, trattino basso e trattino
Der letzte aktive Administrator muss erhalten bleiben|The last active administrator must be kept|Debe quedar al menos un administrador activo|最後の有効な管理者は残す必要があります|Le dernier administrateur actif doit être conservé|Son etkin yönetici korunmalıdır|Den siste aktive administratoren må beholdes|De laatste actieve beheerder moet behouden blijven|Viimeinen aktiivinen ylläpitäjä on säilytettävä|L'ultimo amministratore attivo deve rimanere`;
const WORTE = new Map([
  ...W.split('\n').map((z, i) => { const [k, ...v] = z.split('|'); return [k, [...v, ...W2[i].split('|')]]; }),
  ...W3.split('\n').map(z => { const [k, ...v] = z.split('|'); return [k, v]; })]);
let sprache = 'de';
try { sprache = localStorage.getItem('sprache') || 'de'; } catch {}
if (!SPRACHEN.includes(sprache)) sprache = 'de';
const t = s => WORTE.get(s)?.[SPRACHEN.indexOf(sprache) - 1] ?? s;

// Übersetzt Texte und Hinweise unterhalb eines Elements; translate="no" bleibt unberührt
function uebersetze(wurzel) {
  if (sprache === 'de') return;
  const lauf = document.createTreeWalker(wurzel, NodeFilter.SHOW_TEXT);
  for (let n; (n = lauf.nextNode());) {
    const s = n.textContent.trim();
    if (WORTE.has(s) && !n.parentElement.closest('[translate=no]')) n.textContent = t(s);
  }
  for (const name of ['placeholder', 'aria-label', 'title', 'hx-confirm'])
    wurzel.querySelectorAll(`[${name}]`).forEach(e => e.setAttribute(name, t(e.getAttribute(name))));
}
function richteSpracheEin() {
  document.documentElement.lang = sprache;
  document.title = t(document.body.dataset.titel) + ' – ' + t('Kursauswertung');
  uebersetze(document.body);
  const wahl = document.getElementById('sprache');
  wahl.value = sprache;
  wahl.onchange = () => {
    try { localStorage.setItem('sprache', wahl.value); } catch {}
    location.reload();
  };
}
