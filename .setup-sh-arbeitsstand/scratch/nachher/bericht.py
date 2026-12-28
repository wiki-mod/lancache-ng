"""Baut Tabelle und Stand in den Entwicklungsbericht ein."""
import csv,json,re
R='/opt/lancache_ng/scratch/setup.sh/'
rows=list(csv.DictReader(open(R+'matrix.tsv',encoding='utf-8',newline=''),delimiter='\t',quoting=csv.QUOTE_NONE))
import html
def rd(p): return open(R+p,encoding='utf-8',newline='').read()
def wr(p,s): open(R+p,'w',encoding='utf-8',newline='').write(s)
punkte=[re.sub(r'\*\*(.+?)\*\*',r'<strong>\1</strong>',html.escape(z,quote=False)) for z in rd('stand.txt').split('\n') if z]
alt=rd('entwicklungsbericht_setup_sh.html'); kopf=alt[:alt.index('</style>')+len('</style>\n')]
data=json.dumps([list(r.values()) for r in rows],ensure_ascii=False,separators=(',',':')).replace('</','<\\/')
teil='''<!--TABELLE-->
<style>
#fk { margin: 0 auto 2.5rem; }
#fk .stand { max-width: 85ch; padding-left: 1.2rem; } #fk .stand li { margin: .35rem 0; }
#fk td { min-width: 9ch; }
#fk td.l { min-width: 34ch; } #fk td.l span { display: -webkit-box; -webkit-box-orient: vertical; -webkit-line-clamp: 4; overflow: hidden; }
#fk th:first-child, #fk td:first-child { position: sticky; left: 0; background: var(--surface); min-width: 16ch; max-width: 24ch; }
#fk th:first-child { z-index: 2; background: var(--head); } #fk tr.det td { position: static; }
#fk .leiste { display: flex; flex-wrap: wrap; gap: 8px; margin: .8rem 0; }
#fk input, #fk select, #fk button { font: inherit; font-size: .9rem; color: var(--fg); background: var(--surface); border: 1px solid var(--line); border-radius: 6px; padding: 7px 10px; min-height: 40px; max-width: 100%; }
#fk input { flex: 1 1 220px; min-width: 0; }
#fk button[aria-pressed="true"] { background: var(--accent); color: var(--bg); border-color: var(--accent); }
#fk :focus-visible { outline: 2px solid var(--accent); outline-offset: 2px; }
#fk .tw { max-height: 75vh; overflow: auto; margin: 0; }
#fk th { position: sticky; top: 0; z-index: 1; padding: 0; }
#fk th button { all: unset; cursor: pointer; display: block; padding: 8px 10px; white-space: nowrap; }
#fk th button:focus-visible { outline: 2px solid var(--accent); outline-offset: -2px; }
#fk td.z { text-align: right; }
#fk td:first-child button { all: unset; cursor: pointer; font-family: var(--font-mono); font-size: .82rem; color: var(--accent); overflow-wrap: anywhere; }
#fk dl { display: grid; grid-template-columns: minmax(9ch, 18ch) 1fr; gap: 4px 14px; margin: 0; max-width: 90ch; }
#fk dt { color: var(--muted); } #fk dd { margin: 0; overflow-wrap: anywhere; }
#fk tr.det td { max-width: none; background: var(--code); }
#fk .kan { display: flex; gap: 12px; overflow-x: auto; padding-bottom: 8px; }
#fk .sp { flex: 0 0 250px; background: var(--head); border-radius: 8px; padding: 10px; }
#fk .sp h3 { margin: 0 0 8px; font-size: 1rem; }
#fk .sp div { max-height: 65vh; overflow-y: auto; }
#fk .sp p { margin: 0 0 6px; background: var(--surface); border: 1px solid var(--line); border-radius: 6px; padding: 6px 8px; font-size: .82rem; overflow-wrap: anywhere; }
#fk small { color: var(--muted); }
</style>
<section id="fk">
<h1>Entwicklungsbericht setup.sh</h1>
<ul class="stand">'''+''.join(f'<li>{p}</li>' for p in punkte)+'''</ul>
<p>Eine Zeile je Funktion, auch die entfallenen, dazu die Teile außerhalb von Funktionen und zwei gemeldete Befunde. Ein Tipp auf den Namen zeigt alle Angaben, ein Tipp auf eine Spalte sortiert.</p>
<p><strong>really done</strong> heißt wirklich fertig: überlegt, gesucht, entschieden, geändert (oder begründet unverändert), gegengesucht und ausgeführt, jeder Schritt mit Beleg am heutigen Code, dazu die Endabnahme genau am letzten Commit. Jeder weitere Commit nimmt den Status wieder weg.</p>
<div class="leiste">
<input id="fk-q" type="search" placeholder="Suchen: Name, Zweck, Aufrufer …" aria-label="Suchen">
<select id="fk-h" aria-label="Herkunft"></select><select id="fk-u" aria-label="Urteil"></select><select id="fk-f" aria-label="Fähigkeit"></select><select id="fk-v" aria-label="Vorschlag"></select><select id="fk-e" aria-label="Verdacht"></select><select id="fk-s" aria-label="Status"></select>
<button id="fk-t" type="button" aria-pressed="true">Tabelle</button><button id="fk-k" type="button" aria-pressed="false">Kanban</button>
</div>
<p id="fk-n" aria-live="polite"></p>
<div id="fk-a"></div>
</section>
<script type="application/json" id="fk-d">'''+data+'''</script>
<script>
(function () {
  var K = '''+json.dumps(list(rows[0].keys()),ensure_ascii=False)+''';
  var D = JSON.parse(document.getElementById('fk-d').textContent).map(function (r) { var o = {}; K.forEach(function (k, i) { o[k] = r[i]; }); return o; });
  var ST = ['offen', 'überlegt', 'gesucht', 'entschieden', 'geändert', 'gegengesucht', 'ausgeführt', 'really done'];
  var SP = ['Funktion', 'Status', 'Genauer Stand', 'Vorschlag', 'Begründung', 'Ersparnis geschätzt', 'Herkunft', 'Zeilen', 'Zeilen vorher', 'Fähigkeit', 'Was sie tut', 'Quelle', 'Anzahl Aufrufer', 'Aufrufer', 'Urteil der Matrix', 'Owner laut Matrix', 'Zusammenlegung', 'Verdacht', 'Ergebnis zum Verdacht', 'Begründung zum Verdacht', 'Eingeführt mit', 'Frühere Prüfung', 'Belege', 'Zeile', 'Geprüft an', 'Körper', 'Paket', 'Ursache', 'Wirkung beim Kunden', 'Zeilen geschätzt', 'Freigabe', 'Vorlage in PR 2044', 'Aufrufer und Verträge', 'Prüfung und Rückweg', 'Andere Dateien', 'Abhängigkeit'];
  var LA = { 'Wirkung beim Kunden': 1, 'Prüfung und Rückweg': 1, 'Aufrufer und Verträge': 1, 'Ursache': 1, 'Zusammenlegung': 1, 'Genauer Stand': 1, 'Begründung': 1, 'Was sie tut': 1, 'Aufrufer': 1, 'Verdacht': 1, 'Begründung zum Verdacht': 1, 'Frühere Prüfung': 1, 'Belege': 1 };
  var ZA = { 'Zeilen geschätzt': 1, 'Ersparnis geschätzt': 1, 'Zeilen': 1, 'Zeilen vorher': 1, 'Anzahl Aufrufer': 1, 'Zeile': 1 };
  var sort = 'Zeilen', auf = false, kanban = false, offen = {};
  function el(t, x, c) { var e = document.createElement(t); if (x !== undefined) e.textContent = x; if (c) e.className = c; return e; }
  function $(i) { return document.getElementById(i); }
  function fuell(id, feld, titel, liste) {
    var w = liste || D.map(function (r) { return r[feld]; }).filter(function (v, i, a) { return v && a.indexOf(v) === i; }).sort();
    var o = el('option', titel); o.value = ''; $(id).appendChild(o);
    w.forEach(function (v) { var e = el('option', v); e.value = v; $(id).appendChild(e); });
    $(id).onchange = zeig;
  }
  fuell('fk-h', 'Herkunft', 'Herkunft: alle'); fuell('fk-u', 'Urteil der Matrix', 'Urteil: alle'); fuell('fk-f', 'Fähigkeit', 'Fähigkeit: alle'); fuell('fk-v', 'Vorschlag', 'Vorschlag: alle'); fuell('fk-e', 'Ergebnis zum Verdacht', 'Verdacht: alle'); fuell('fk-s', 'Status', 'Status: alle', ST);
  $('fk-q').oninput = zeig;
  $('fk-t').onclick = function () { kanban = false; zeig(); }; $('fk-k').onclick = function () { kanban = true; zeig(); };
  function zeig() {
    var q = $('fk-q').value.toLowerCase();
    var F = [['fk-h', 'Herkunft'], ['fk-u', 'Urteil der Matrix'], ['fk-f', 'Fähigkeit'], ['fk-v', 'Vorschlag'], ['fk-e', 'Ergebnis zum Verdacht'], ['fk-s', 'Status']];
    var R = D.filter(function (r) {
      return F.every(function (f) { return !$(f[0]).value || r[f[1]] === $(f[0]).value; }) &&
        (!q || K.some(function (k) { return r[k].toLowerCase().indexOf(q) >= 0; }));
    });
    R.sort(function (a, b) {
      var d = ZA[sort] ? (+a[sort] || 0) - (+b[sort] || 0) : sort === 'Status' ? ST.indexOf(a[sort]) - ST.indexOf(b[sort]) : a[sort].localeCompare(b[sort], 'de');
      return (auf ? d : -d) || a.Funktion.localeCompare(b.Funktion);
    });
    var z = R.reduce(function (s, r) { return s + (+r.Zeilen); }, 0), v = R.reduce(function (s, r) { return s + (+r['Zeilen vorher']); }, 0);
    $('fk-n').textContent = R.length + ' von ' + D.length + ' Zeilen der Tabelle, ' + z.toLocaleString('de') + ' Codezeilen, vorher ' + v.toLocaleString('de') + '.';
    $('fk-t').setAttribute('aria-pressed', !kanban); $('fk-k').setAttribute('aria-pressed', kanban);
    $('fk-a').replaceChildren(kanban ? brett(R) : tab(R));
  }
  function brett(R) {
    var b = el('div', undefined, 'kan');
    ST.forEach(function (s) {
      var X = R.filter(function (r) { return r.Status === s; }), c = el('div', undefined, 'sp'), l = el('div');
      c.appendChild(el('h3', s + ' (' + X.length + ')'));
      X.forEach(function (r) { var p = el('p'); p.appendChild(el('code', r.Funktion)); p.appendChild(el('br')); p.appendChild(el('small', r.Herkunft + ', ' + r.Zeilen + ' Zeilen, ' + (r['Fähigkeit'] || 'ohne Fähigkeit'))); l.appendChild(p); });
      c.appendChild(l); b.appendChild(c);
    });
    return b;
  }
  function tab(R) {
    var w = el('div', undefined, 'tw'), t = el('table'), h = el('thead'), tr = el('tr'), b = el('tbody');
    SP.forEach(function (k) {
      var th = el('th'), bt = el('button', k + (sort === k ? (auf ? ' ▲' : ' ▼') : '')); bt.type = 'button';
      if (sort === k) th.setAttribute('aria-sort', auf ? 'ascending' : 'descending');
      bt.onclick = function () { if (sort === k) auf = !auf; else { sort = k; auf = !ZA[k]; } zeig(); };
      th.appendChild(bt); tr.appendChild(th);
    });
    h.appendChild(tr); t.appendChild(h);
    R.forEach(function (r) {
      var x = el('tr');
      SP.forEach(function (k, i) {
        var td = el('td', i && !LA[k] ? r[k] : undefined, ZA[k] ? 'z' : LA[k] ? 'l' : ''); if (LA[k]) td.appendChild(el('span', r[k]));
        if (!i) { var bt = el('button', r[k]); bt.type = 'button'; bt.setAttribute('aria-expanded', !!offen[r[k]]); bt.onclick = function () { offen[r[k]] = !offen[r[k]]; zeig(); }; td.appendChild(bt); }
        x.appendChild(td);
      });
      b.appendChild(x);
      if (offen[r.Funktion]) {
        var d = el('tr', undefined, 'det'), c = el('td'), l = el('dl'); c.colSpan = SP.length;
        K.forEach(function (k) { if (r[k]) { l.appendChild(el('dt', k)); l.appendChild(el('dd', r[k])); } });
        c.appendChild(l); d.appendChild(c); b.appendChild(d);
      }
    });
    t.appendChild(b); w.appendChild(t); return w;
  }
  zeig();
})();
</script>
<!--/TABELLE-->
'''
wr('entwicklungsbericht_setup_sh.html',kopf+teil)
wr('entwicklungsbericht_setup_sh.md','# Entwicklungsbericht setup.sh\n\n'+rd('stand.txt').replace('\n','\n\n')+'Die eine Tabelle ist matrix.tsv; die Ansicht mit Sortierung und Kanban ist entwicklungsbericht_setup_sh.html. Bericht vom 05.12.2026: archiv/.\n')
print(len(kopf)+len(teil),'Zeichen',len(rows),'Zeilen')
