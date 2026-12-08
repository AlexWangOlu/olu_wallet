'use strict';
// Rendering only. Authoritative data and mutations are handled in studio.js.
const renderStudio = (() => {
  function button(action, title, key = '', cls = 'minor') {
    return `<button class="${cls}" data-act="${action}" data-key="${enc(key)}">${title}</button>`;
  }
  const empty = (t) => `<p class="empty">${t}</p>`;
  const list = (title, count, rows, none) =>
    `<section class="box wide"><div class="sectionhead"><h2>${title}</h2><span class="tag">${count}</span></div><div class="rows">${rows || empty(none)}</div></section>`;
  function render(db, tab) {
    const players = Array.from(db.players || []),
      stations = Array.from(db.stations || []),
      logs = Array.from(db.history || []),
      counts = db.counts;
    const total = Object.values(counts).reduce((a, b) => a + b, 0),
      online = stations.filter((s) => s.active).length;
    $('heading').textContent = tabs[tab];
    navigation.update(tab);
    document
      .querySelectorAll('[data-tab]')
      .forEach((el) => el.setAttribute('aria-current', el.dataset.tab === tab ? 'page' : 'false'));
    if (tab === 'desk') {
      const metrics = Object.entries(kinds)
        .map(([k, v]) => `<span>${v} <b>${counts[k]}</b></span>`)
        .join('');
      const week = db.week || [],
        peak = Math.max(1, ...week.map((d) => d.n));
      const chart = `<div class="weekly" aria-label="Documents issued this week">${week.map((d) => `<i style="height:${Math.max(6, (100 * d.n) / peak)}%" title="${enc(d.date)} · ${d.n} items"></i>`).join('')}</div>`;
      const recent = logs
        .slice(0, 2)
        .map(
          (l) =>
            `<div class="row"><div><strong>${enc(l.action)}</strong><small>${enc(l.subject)}</small></div><time>${stamp(l.at)}</time></div>`,
        )
        .join('');
      const offices = stations
        .slice(0, 2)
        .map(
          (s) =>
            `<div class="row"><strong>${enc(s.name)}</strong><span class="tag">${s.active ? 'Open' : 'Paused'}</span></div>`,
        )
        .join('');
      const summary = (title, go, rows, none) =>
        `<section class="box"><div class="sectionhead"><h2>${title}</h2><button class="minor" data-tab="${go}" aria-label="View${title}">View →</button></div><div class="rows">${rows || empty(none)}</div></section>`;
      $('view').innerHTML =
        `<div class="grid"><section class="box volume"><div class="sectionhead"><h2>Total issued</h2><span class="tag">Open ${online} / ${stations.length}</span></div><div class="row"><div class="number">${total}</div><div class="spark">${chart}<small>Last seven days ${week.reduce((n, d) => n + d.n, 0)} items</small></div></div><div class="bar">${Object.keys(
          kinds,
        )
          .map((k) => `<i style="width:${(100 * counts[k]) / (total || 1)}%"></i>`)
          .join(
            '',
          )}</div><div class="metrics">${metrics}</div></section><section class="box"><div class="sectionhead"><h2>Issue document</h2><span class="tag">Online ${players.length}</span></div><div class="pair"><div><label for="who">Holder</label><select id="who" class="field">${players.map((p) => `<option value="${p.id}">${enc(p.name)} · ${p.id}</option>`).join('')}</select></div><div><label for="kind">Document type</label><select id="kind" class="field">${Object.entries(
          kinds,
        )
          .map(([k, v]) => `<option value="${k}">${v}</option>`)
          .join(
            '',
          )}</select></div></div><div class="row"><span class="muted" id="hasPhoto"></span>${button('issue', 'Issue document', '', 'btn primary')}</div></section>${summary('Latest activity', 'journal', recent, 'No activity yet')}${summary('Locations', 'stations', offices, 'No offices yet')}</div>`;
      const update = () => {
        const p = players.find((p) => p.id === Number($('who').value));
        $('hasPhoto').textContent = p?.photo ? 'Photo archived' : 'No portrait on file';
        document.querySelector('[data-act="issue"]').disabled =
          !p;
      };
      $('who').onchange = $('kind').onchange = update;
      update();
    } else if (tab === 'stations') {
      const sites = [db.shop, ...stations].filter(Boolean);
      const rows = sites.map(s => `<div class="row"><div><strong>${enc(s.name)}</strong><small>${s.id==='boutique'?'Leather Goods':'Registry office'} · ${s.active?'Open':'Paused'} · ${s.blip?.enabled?'Visible on map':'Blip hidden'}</small><small>${[s.pos.x,s.pos.y,s.pos.z].map(v=>Number(v).toFixed(2)).join(', ')} · ${Math.round(s.pos.h)}°</small></div><div class="actions">${button('configure','Settings',s.id)}${button('move','Move here',s.id)}${button('toggle',s.active?'Pause':'Enable',s.id)}${s.id==='boutique'?'':button('delete','Delete',s.id,'minor danger')}</div></div>`).join('');
      $('view').innerHTML = `<section class="box"><div class="sectionhead"><h2>Locations <span class="tag">${sites.length}</span></h2>${button('create','＋ Add office','','btn primary')}</div><div class="rows">${rows || empty('No locations yet')}</div></section>`;
    } else {
      const rows = logs
        .map(
          (l) =>
            `<div class="row"><div><strong>${enc(l.action)}</strong><small>${enc(l.subject)}</small></div><div><strong>${enc(l.actor)}</strong><small>${stamp(l.at)}</small></div></div>`,
        )
        .join('');
      $('view').innerHTML = list('Recent activity', logs.length, rows, 'No activity yet');
    }
  }
  return render;
})();