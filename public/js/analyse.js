async function zeigen() {
  const d = await api(kursUrl($('symbol').value.trim(), {von: $('von').value, bis: $('bis').value, fenster: $('fenster').value}));
  $('ergebnis').hidden = false; // vor dem Zeichnen, sonst haben die Diagramme keine Größe
  const k = d.kennzahlen, pct = x => (x * 100).toFixed(1) + ' %';
  $('zahlen').innerHTML = [['Rendite', pct(k.rendite)], ['Rendite p. a.', pct(k.renditeProJahr)],
    ['Volatilität p. a.', pct(k.volatilitaet)], ['Max. Drawdown', pct(k.maxDrawdown)],
    ['Hoch', k.hoch.toFixed(2)], ['Tief', k.tief.toFixed(2)]]
    .map(([n, w]) => `<div class="col-6 col-md-2"><div class="card card-body p-2"><div class="text-secondary">${t(n)}</div><div class="h2 m-0">${w}</div></div></div>`).join('');
  male('chart', 'line', d.kurse.map(x => x.datum), [
    reihe('Schlusskurs', d.kurse.map(x => x.schluss), '#206bc4'),
    reihe('SMA 50', d.sma50, '#f59f00'), reihe('SMA 200', d.sma200, '#d63939')]);
  analyse(d);
  verteilungen(d.kurse);
}
function verteilungen(kurse) {
  const datum = kurse.map(x => x.datum), p = kurse.map(x => x.schluss);

  let spitze = 0;
  male('cDrawdown', 'line', datum,
    [reihe('Drawdown', p.map(x => (x / (spitze = Math.max(spitze, x)) - 1) * 100), '#d63939')]);

  // Jahresrendite: Schluss gegen Schluss des Vorjahres (erstes Jahr ab Beginn)
  const jahre = new Map();
  kurse.forEach(x => jahre.set(x.datum.slice(0, 4), x.schluss));
  let basis = p[0];
  const jr = [...jahre.values()].map(e => { const r = (e / basis - 1) * 100; basis = e; return r; });
  male('cJahre', 'bar', [...jahre.keys()], [{label: t('Rendite'), data: jr, backgroundColor: farben(jr)}]);

  // Klassen zu 1 %, Ausreißer landen in den Randklassen
  const klassen = Array.from({length: 11}, (_, i) => i - 5), anzahl = klassen.map(() => 0);
  for (let i = 1; i < p.length; i++) {
    const r = Math.round((p[i] / p[i - 1] - 1) * 100);
    anzahl[Math.max(-5, Math.min(5, r)) + 5]++;
  }
  male('cVerteilung', 'bar', klassen.map(k => (k === -5 ? '≤ ' : k === 5 ? '≥ ' : '') + k + ' %'),
    [{label: t('Tage'), data: anzahl, backgroundColor: farben(klassen)}]);
}
let letzte;
function analyse(d) {
  letzte = d;
  const datum = d.kurse.map(x => x.datum), n = ' (' + $('fenster').value + ' Tage)';
  male('cGleitend', 'line', datum, [
    reihe('Schlusskurs', d.kurse.map(x => x.schluss), '#206bc4'),
    reihe('Mittelwert' + n, d.mittel, '#f59f00'),
    reihe('Maximum' + n, d.max, '#2fb344'),
    reihe('Minimum' + n, d.min, '#d63939')]);
  male('cVola', 'line', datum,
    [reihe('Volatilität' + n, d.vola.map(x => x === null ? null : x * 100), '#ae3ec9')]);
  $('werte').replaceChildren(...d.kurse.map((x, i) => {
    const z = document.createElement('tr');
    [x.datum, x.schluss.toFixed(2), d.normiert[i].toFixed(2)].forEach(w => z.insertCell().textContent = w);
    return z;
  }).slice(-30).reverse());
}
$('export').onclick = () => lauf(async () => {
  if (!letzte) throw new Error('Zuerst einen Wert auswerten');
  const zahl = x => x === null ? '' : String(x).replace('.', ',');
  const zeilen = letzte.kurse.map((x, i) => [x.datum, zahl(x.schluss),
    ...['normiert', 'mittel', 'max', 'min', 'vola'].map(n => zahl(letzte[n][i]))].join(';'));
  const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob(['Datum;Schlusskurs;Normiert;Mittelwert;Maximum;Minimum;Volatilitaet\n'
    + zeilen.join('\n')], {type: 'text/csv'}));
  a.download = 'analyse.csv';
  a.click();
  URL.revokeObjectURL(a.href);
});
$('merken').onclick = () => lauf(async () => {
  const s = $('symbol').value.trim();
  if (!s) throw new Error('Keine Symbole angegeben');
  await api('/api/watchlist/' + encodeURIComponent(s), {method: 'POST'});
});
verbindeAuswahl(['symbol', 'von', 'bis', 'fenster'], zeigen);
