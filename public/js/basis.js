// Gemeinsam für alle Seiten: Meldungen, Aufrufe der REST-Schnittstelle, htmx-Anbindung
const $ = id => document.getElementById(id);

function melde(text, art = '') {
  const m = $('meldung');
  m.replaceChildren();
  if (!text) return;
  const d = document.createElement('div');
  d.className = art ? 'alert alert-' + art : 'text-secondary mb-2';
  d.textContent = t(text);
  m.append(d);
}
async function api(pfad, opt) {
  const r = await fetch(pfad, opt), d = await r.json();
  if (r.status === 401) location.href = '/anmelden';
  if (!r.ok) throw new Error(d.statusMessage || r.statusText);
  return d;
}
async function lauf(f) {
  melde('Lädt …');
  try { await f(); melde(''); }
  catch (e) { melde(e.message, 'danger'); }
}

document.addEventListener('htmx:beforeRequest', () => melde('Lädt …'));
document.addEventListener('htmx:afterRequest', e => {
  const {successful, elt, xhr} = e.detail;
  if (successful) {
    // Ohne eigene Meldung in der Antwort verschwindet nur der Ladehinweis
    if (!xhr.responseText.includes('id="meldung" role="status" hx-swap-oob')) melde('');
    if (elt.hasAttribute('data-leeren')) elt.reset();
    return;
  }
  let text = 'Server nicht erreichbar';
  try { text = JSON.parse(xhr.responseText).statusMessage; } catch {}
  melde(text, 'danger');
});
document.addEventListener('htmx:load', e => uebersetze(e.detail.elt));
document.addEventListener('htmx:oobAfterSwap', e => uebersetze(e.detail.target));

richteSpracheEin();
