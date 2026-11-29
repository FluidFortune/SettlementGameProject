'use strict';
// Interactive examples from the design handoff, rebuilt for the web.
// They are design illustrations, not game mechanics.
(function () {
  const el = (tag, attrs, html) => { const e = document.createElement(tag); if (attrs) for (const k in attrs) e.setAttribute(k, attrs[k]); if (html !== undefined) e.innerHTML = html; return e; };
  const fmt = (x) => (Math.round(x * 10) / 10).toFixed(1);

  // ---- 14. The first agricultural economy
  function sim(root) {
    const H = [
      { name: 'Hale', residents: 4, labor: 0.4 },
      { name: 'Household B', residents: 5, labor: 0.3 },
      { name: 'Household C', residents: 3, labor: 0.2 },
      { name: 'Household D', residents: 2, labor: 0.1 },
    ];
    const POL = [
      ['equal', 'Cooperative: equal household shares'],
      ['pop', 'Cooperative: population-based shares'],
      ['labor', 'Cooperative: labor-based shares'],
      ['private', 'Private ownership: owner return plus labor compensation'],
    ];
    root.innerHTML = `<div class="dw-card"><h4 class="dw-title">The first agricultural economy</h4>
      <p class="dw-sub">Four households contribute different amounts of labor to one agricultural operation.</p>
      <div class="dw-controls">
        <label>Harvest production <output id="sim-h"></output><input type="range" id="sim-harvest" min="200" max="1000" step="50" value="500"></label>
        <label>Seed, animal feed and operating requirements <output id="sim-o"></output><input type="range" id="sim-op" min="0" max="300" step="25" value="100"></label>
      </div>
      <fieldset class="dw-policies"><legend>Ownership and distribution policy</legend>${POL.map((p, i) => `<label><input type="radio" name="sim-pol" value="${p[0]}"${i === 3 ? ' checked' : ''}> ${p[1]}</label>`).join('')}</fieldset>
      <label class="dw-owner">Owner's residual share <output id="sim-r"></output><input type="range" id="sim-res" min="0" max="100" step="5" value="50"><small>The remaining surplus is distributed according to labor contribution.</small></label>
      <div class="dw-stats"><div><span>Distributable surplus</span><strong id="sim-s"></strong></div><div><span>Largest to smallest household allocation</span><strong id="sim-ratio"></strong></div></div>
      <div id="sim-rows" class="dw-rows" aria-live="polite"></div></div>`;
    const $ = (id) => root.querySelector('#' + id);
    function update() {
      const harvest = +$('sim-harvest').value, op = +$('sim-op').value, res = +$('sim-res').value / 100;
      const pol = root.querySelector('input[name=sim-pol]:checked').value;
      const surplus = Math.max(0, harvest - op);
      const people = H.reduce((a, h) => a + h.residents, 0);
      const alloc = H.map((h, i) => {
        if (pol === 'equal') return surplus / H.length;
        if (pol === 'pop') return surplus * h.residents / people;
        if (pol === 'labor') return surplus * h.labor;
        return (i === 0 ? surplus * res : 0) + surplus * (1 - res) * h.labor;
      });
      $('sim-h').textContent = harvest + ' kg';
      $('sim-o').textContent = op + ' kg';
      $('sim-r').textContent = Math.round(res * 100) + '%';
      $('sim-s').textContent = surplus + ' kg';
      root.querySelector('.dw-owner').hidden = pol !== 'private';
      const max = Math.max(...alloc), min = Math.min(...alloc);
      $('sim-ratio').textContent = min > 0 ? fmt(max / min) + ':1' : (max > 0 ? 'all to one' : '—');
      $('sim-rows').innerHTML = H.map((h, i) => `<div class="dw-row"><div class="dw-row-head"><strong>${h.name}</strong><span>${fmt(alloc[i])} kg</span></div>
        <div class="dw-bar"><span style="width:${max > 0 ? (alloc[i] / max * 100) : 0}%"></span></div>
        <small>${h.residents} residents · ${Math.round(h.labor * 100)}% of contributed labor · ${fmt(alloc[i] / h.residents)} kg per resident</small></div>`).join('');
    }
    root.addEventListener('input', update);
    update();
  }

  // ---- 16. The character of a community
  function profile(root) {
    const DIMS = ['Collective responsibility', 'Individual autonomy', 'Economic opportunity', 'Wealth concentration', 'Institutional trust', 'Political concentration', 'Cultural vitality', 'Privacy'];
    const P = [
      ['Agricultural cooperative', [88, 64, 58, 22, 78, 24, 56, 76]],
      ['Private commercial town', [44, 84, 83, 69, 63, 38, 71, 78]],
      ['Authoritarian industrial city', [64, 25, 62, 74, 32, 94, 34, 15]],
      ['Mixed civic community', [74, 76, 72, 42, 75, 36, 80, 74]],
    ];
    root.innerHTML = `<div class="dw-card"><h4 class="dw-title">The character of a community</h4><p class="dw-sub">Eight dimensions on an illustrative 0–100 scale.</p>
      <div class="dw-tabs" role="tablist">${P.map((p, i) => `<button type="button" role="tab" aria-selected="${i === 0}" data-i="${i}">${p[0]}</button>`).join('')}</div>
      <div class="dw-rows" id="prof-rows" aria-live="polite"></div></div>`;
    function show(i) {
      root.querySelectorAll('.dw-tabs button').forEach((b) => b.setAttribute('aria-selected', String(+b.dataset.i === i)));
      root.querySelector('#prof-rows').innerHTML = DIMS.map((d, k) => `<div class="dw-row"><div class="dw-row-head"><span>${String(k + 1).padStart(2, '0')} ${d}</span><strong>${P[i][1][k]}</strong></div><div class="dw-bar"><span style="width:${P[i][1][k]}%"></span></div></div>`).join('');
    }
    root.addEventListener('click', (e) => { const b = e.target.closest('button[data-i]'); if (b) show(+b.dataset.i); });
    show(0);
  }

  // ---- 22. The farmland question
  function farmland(root) {
    const O = [
      ['Establish a community cooperative', 'Shared ownership, negotiated labor and distribution obligations.', 'Establishes shared ownership and requires a subsequent distribution agreement.'],
      ['Recognize private family ownership', 'Independent investment, private returns and potential employment relationships.', 'Establishes a private agricultural asset and permits the development of labor contracts and unequal household wealth.'],
      ['Negotiate a mixed arrangement', 'Private cultivation rights with selected shared resources and obligations.', 'Requires negotiation of ownership rights, shared facilities and maintenance responsibilities.'],
      ['Postpone the decision', 'No immediate expansion. Existing production arrangements continue.', 'Preserves the current arrangements but delays additional agricultural capacity.'],
    ];
    root.innerHTML = `<div class="dw-card dw-decision"><h4 class="dw-title">The Farmland Question</h4><p class="dw-sub">Illustrative in-game decision · Spring 1825</p>
      <p>The settlement has identified fertile land beyond the original homestead. Expanding agricultural production could improve food security and create opportunities for trade.</p>
      <p>However, the households disagree about how the new farmland should be owned and managed.</p>
      <div class="dw-quotes"><blockquote><strong>Abel Hale</strong><p>A family willing to invest its labor and resources should be entitled to the benefits of that investment.</p></blockquote>
      <blockquote><strong>A neighboring household</strong><p>The land will provide food for all of us. Surely we should all have a share in its ownership.</p></blockquote></div>
      <fieldset class="dw-options"><legend>Choice</legend>${O.map((o, i) => `<label><input type="radio" name="farm" value="${i}"${i === 0 ? ' checked' : ''}><span><strong>${o[0]}</strong><small>${o[1]}</small></span></label>`).join('')}</fieldset>
      <div class="dw-consequence" aria-live="polite"><span>Potential immediate consequences</span><p id="farm-c"></p></div></div>`;
    const upd = () => { root.querySelector('#farm-c').textContent = O[+root.querySelector('input[name=farm]:checked').value][2]; };
    root.addEventListener('change', upd);
    upd();
  }

  const W = { sim, profile, farmland };
  document.querySelectorAll('.dwidget[data-widget]').forEach((w) => { const f = W[w.dataset.widget]; if (f) f(w); });
})();
