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
      const chart = `<div class="weekly" aria-label="${WalletUI.text('ui_views_1_0')}">${week.map((d) => `<i style="height:${Math.max(6, (100 * d.n) / peak)}%" title="${enc(d.date)} · ${d.n}${WalletUI.text('ui_views_2_0')}"></i>`).join('')}</div>`;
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
            `<div class="row"><strong>${enc(s.name)}</strong><span class="tag">${s.active ? WalletUI.text('ui_views_3') : WalletUI.text('ui_views_4')}</span></div>`,
        )
        .join('');
      const summary = (title, go, rows, none) =>
        `<section class="box"><div class="sectionhead"><h2>${title}</h2><button class="minor" data-tab="${go}" aria-label="${WalletUI.text('ui_views_5_0')}${title}">${WalletUI.text('ui_views_6_2')}</button></div><div class="rows">${rows || empty(none)}</div></section>`;
      $('view').innerHTML =
        `<div class="grid"><section class="box volume"><div class="sectionhead"><h2>${WalletUI.text('ui_views_7_4')}</h2><span class="tag">${WalletUI.text('ui_views_7_7')}${online} / ${stations.length}</span></div><div class="row"><div class="number">${total}</div><div class="spark">${chart}<small>${WalletUI.text('ui_views_8_1')}${week.reduce((n, d) => n + d.n, 0)}${WalletUI.text('ui_views_9_0')}</small></div></div><div class="bar">${Object.keys(
          kinds,
        )
          .map((k) => `<i style="width:${(100 * counts[k]) / (total || 1)}%"></i>`)
          .join(
            '',
          )}</div><div class="metrics">${metrics}</div></section><section class="box"><div class="sectionhead"><h2>${WalletUI.text('ui_views_10_5')}</h2><span class="tag">${WalletUI.text('ui_views_10_8')}${players.length}</span></div><div class="pair"><div><label for="who">${WalletUI.text('ui_views_11_5')}</label><select id="who" class="field">${players.map((p) => `<option value="${p.id}">${enc(p.name)} · ${p.id}</option>`).join('')}</select></div><div><label for="kind">${WalletUI.text('ui_views_12_4')}</label><select id="kind" class="field">${Object.entries(
          kinds,
        )
          .map(([k, v]) => `<option value="${k}">${v}</option>`)
          .join(
            '',
          )}</select></div></div><div class="row"><span class="muted" id="hasPhoto"></span>${button('issue', WalletUI.text('ui_views_13'), '', 'btn primary')}</div></section>${summary(WalletUI.text('ui_views_14'), 'journal', recent, WalletUI.text('ui_views_15'))}${summary(WalletUI.text('ui_views_16'), 'stations', offices, WalletUI.text('ui_views_17'))}</div>`;
      const update = () => {
        const p = players.find((p) => p.id === Number($('who').value));
        $('hasPhoto').textContent = p?.photo ? WalletUI.text('ui_views_18') : WalletUI.text('ui_views_19');
        document.querySelector('[data-act="issue"]').disabled =
          !p;
      };
      $('who').onchange = $('kind').onchange = update;
      update();
    } else if (tab === 'stations') {
      const priceKeys = ['reader_quick_print', 'reader_fine_print', 'reader_master_print'];
      const qualityKeys = ['press_rough', 'press_fine', 'press_master'];
      const prices = priceKeys.map((key, index) => `<label class="row">
        <span><strong>${enc(WalletUI.text(key))}</strong><small>${enc(WalletUI.text(qualityKeys[index]))}</small></span>
        <input class="field" name="pressPrice" type="number" min="1" max="2147483647" step="1" required value="${Number(db.pressPrices?.[index])}">
      </label>`).join('');
      const priceForm = `<form id="pressPrices" class="box"><div class="sectionhead"><h2>${enc(WalletUI.text('press_prices'))}</h2><button class="btn primary" type="submit">${enc(WalletUI.text('press_save_prices'))}</button></div>${prices}</form>`;
      const sites = [db.shop, ...stations].filter(Boolean);
      const rows = sites.map(s => `<div class="row"><div><strong>${enc(s.name)}</strong><small>${s.role==='press'?WalletUI.text('ui_views_20'):s.id==='boutique'?WalletUI.text('ui_views_21'):WalletUI.text('ui_views_22')} · ${s.active?WalletUI.text('ui_views_23'):WalletUI.text('ui_views_24')} · ${s.blip?.enabled?WalletUI.text('ui_views_25'):WalletUI.text('ui_views_26')}</small><small>${[s.pos.x,s.pos.y,s.pos.z].map(v=>Number(v).toFixed(2)).join(', ')} · ${Math.round(s.pos.h)}°</small></div><div class="actions">${button('configure',WalletUI.text('ui_views_27'),s.id)}${button('move',WalletUI.text('ui_views_28'),s.id)}${button('toggle',s.active?WalletUI.text('ui_views_29'):WalletUI.text('ui_views_30'),s.id)}${s.id==='boutique'?'':button('delete',WalletUI.text('ui_views_31'),s.id,'minor danger')}</div></div>`).join('');
      $('view').innerHTML = `<section class="box"><div class="sectionhead"><h2>${WalletUI.text('ui_views_32_3')}<span class="tag">${sites.length}</span></h2>${button('createPress',WalletUI.text('ui_views_33'),'','btn')}${button('create',WalletUI.text('ui_views_34'),'','btn primary')}</div><div class="rows">${rows || empty(WalletUI.text('ui_views_35'))}</div></section>${priceForm}`;
    } else {
      const rows = logs
        .map(
          (l) =>
            `<div class="row"><div><strong>${enc(l.action)}</strong><small>${enc(l.subject)}</small></div><div><strong>${enc(l.actor)}</strong><small>${stamp(l.at)}</small></div></div>`,
        )
        .join('');
      $('view').innerHTML = list(WalletUI.text('ui_views_36'), logs.length, rows, WalletUI.text('ui_views_37'));
    }
  }
  return render;
})();