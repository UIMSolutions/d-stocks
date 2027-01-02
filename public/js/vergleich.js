async function zeigen() {
  const s = [$('symbol').value.trim(), $('vergleich').value.trim()];
  const zeitraum = {von: $('von').value, bis: $('bis').value};
  const [a, b] = await Promise.all(s.map(x => api(kursUrl(x, zeitraum))));
  const andere = new Map(b.kurse.map(x => [x.datum, x.schluss]));
  const gemeinsam = a.kurse.filter(x => andere.has(x.datum));
  if (gemeinsam.length < 2) throw new Error('Keine gemeinsamen Handelstage für den Vergleich');
  const a0 = gemeinsam[0].schluss, b0 = andere.get(gemeinsam[0].datum);
  $('ergebnis').hidden = false;
  male('cVergleich', 'line', gemeinsam.map(x => x.datum), [
    reihe(s[0].toUpperCase(), gemeinsam.map(x => x.schluss / a0 * 100), '#206bc4'),
    reihe(s[1].toUpperCase(), gemeinsam.map(x => andere.get(x.datum) / b0 * 100), '#f59f00')]);
}
verbindeAuswahl(['symbol', 'vergleich', 'von', 'bis'], zeigen);
