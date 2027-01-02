// Zeichenhilfen für Chart.js
const kursUrl = (symbol, werte) => '/api/kurse/' + encodeURIComponent(symbol) + '?' + new URLSearchParams(werte);

// Zeichnet höchstens rund 1500 Punkte; je Abschnitt bleiben Minimum und Maximum erhalten.
// Kennzahlen und Balkendiagramme rechnen weiter mit allen Daten.
function ausduennen(labels, datasets, max = 1500) {
  if (labels.length <= max) return {labels, datasets};
  const w = datasets[0].data, schritt = Math.ceil(labels.length / (max / 2));
  const wahl = new Set([0, labels.length - 1]);
  for (let a = 0; a < labels.length; a += schritt) {
    let lo = a, hi = a;
    for (let i = a; i < Math.min(a + schritt, labels.length); i++) {
      if (w[i] < w[lo]) lo = i;
      if (w[i] > w[hi]) hi = i;
    }
    wahl.add(lo).add(hi);
  }
  const idx = [...wahl].sort((x, y) => x - y);
  return {labels: idx.map(i => labels[i]),
    datasets: datasets.map(d => ({...d, data: idx.map(i => d.data[i])}))};
}
const charts = {};
function male(id, type, labels, datasets) {
  charts[id]?.destroy();
  charts[id] = new Chart($(id), {type, data: type === 'line' ? ausduennen(labels, datasets) : {labels, datasets},
    options: {animation: false, interaction: {mode: 'index', intersect: false},
      plugins: {legend: {display: datasets.length > 1}}}});
}
const reihe = (label, data, farbe, extra = {}) =>
  ({label: label.replace(/^[^(]+?(?= \(|$)/, t), data, borderColor: farbe, backgroundColor: farbe, pointRadius: 0, borderWidth: 1.5, ...extra});
const farben = w => w.map(x => x < 0 ? '#d63939' : '#2fb344');


// Übernimmt die Felder aus der Adresse und schreibt sie beim Absenden dorthin zurück
function verbindeAuswahl(felder, zeigen) {
  const p = new URLSearchParams(location.search);
  felder.forEach(f => { if (p.has(f)) $(f).value = p.get(f); });
  const los = () => lauf(async () => {
    history.replaceState(null, '', '?' + new URLSearchParams(felder.map(f => [f, $(f).value.trim()])));
    await zeigen();
  });
  $('auswahl').addEventListener('submit', e => { e.preventDefault(); los(); });
  if (felder.every(f => !$(f).required || $(f).value)) los();
}
