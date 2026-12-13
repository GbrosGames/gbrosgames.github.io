/* Chronicle search: filters and ranks the post cards already on the page against /chronicle/search.json.
   No library. The index loads on first use; ?q= in the address makes a search linkable. */
(function () {
  var form = document.querySelector('.search[data-index]');
  if (!form) return;
  var input = form.querySelector('input[name="q"]');
  var grid = document.getElementById('chronicle-cards');
  var status = document.getElementById('chronicle-status');
  var empty = document.getElementById('chronicle-empty');
  var cards = Array.prototype.slice.call(grid.children);
  cards.forEach(function (c, i) { c.dataset.order = i; });
  var index = null, loading = null;

  function load() {
    if (index) return Promise.resolve(index);
    if (!loading) {
      loading = fetch(form.dataset.index).then(function (r) { return r.json(); }).then(function (data) {
        index = {};
        data.forEach(function (p) {
          index[p.url] = {
            title: p.title.toLowerCase(),
            meta: (p.tags + ' ' + p.categories).toLowerCase(),
            text: p.text.toLowerCase()
          };
        });
        return index;
      });
    }
    return loading;
  }

  function score(entry, terms) {
    var total = 0;
    for (var i = 0; i < terms.length; i++) {
      var t = terms[i], s = 0;
      if (entry.title.indexOf(t) !== -1) s += 10;
      if (entry.meta.indexOf(t) !== -1) s += 5;
      if (entry.text.indexOf(t) !== -1) s += 1;
      if (!s) return 0; /* every word must be found somewhere */
      total += s;
    }
    return total;
  }

  function show(q) {
    var terms = q.toLowerCase().split(/\s+/).filter(Boolean);
    if (!terms.length) {
      cards.sort(function (a, b) { return a.dataset.order - b.dataset.order; });
      cards.forEach(function (c) { c.hidden = false; grid.appendChild(c); });
      status.textContent = '';
      empty.hidden = true;
      return;
    }
    load().then(function (idx) {
      var hits = 0;
      cards.forEach(function (c) {
        var e = idx[c.getAttribute('href')];
        c.dataset.score = e ? score(e, terms) : 0;
        c.hidden = c.dataset.score == 0;
        if (!c.hidden) hits++;
      });
      cards.slice().sort(function (a, b) { return (b.dataset.score - a.dataset.score) || (a.dataset.order - b.dataset.order); })
        .forEach(function (c) { grid.appendChild(c); });
      status.textContent = hits ? hits + (hits === 1 ? ' entry' : ' entries') + ' for “' + q.trim() + '”' : '';
      empty.hidden = hits > 0;
    }).catch(function () { status.textContent = 'The search index could not be read. Every entry is listed below.'; });
  }

  function sync(q) {
    var url = new URL(window.location.href);
    if (q.trim()) url.searchParams.set('q', q.trim()); else url.searchParams.delete('q');
    history.replaceState(null, '', url);
  }

  var timer;
  input.addEventListener('input', function () {
    clearTimeout(timer);
    timer = setTimeout(function () { show(input.value); sync(input.value); }, 120);
  });
  input.addEventListener('focus', function () { load().catch(function () {}); }, { once: true });
  input.addEventListener('keydown', function (e) { if (e.key === 'Escape') { input.value = ''; show(''); sync(''); } });
  form.addEventListener('submit', function (e) { e.preventDefault(); show(input.value); sync(input.value); });
  /* "/" jumps to search, as on most docs sites, unless the reader is already typing somewhere. */
  document.addEventListener('keydown', function (e) {
    var tag = (document.activeElement || {}).tagName;
    if (e.key === '/' && tag !== 'INPUT' && tag !== 'TEXTAREA' && !e.metaKey && !e.ctrlKey) { e.preventDefault(); input.focus(); }
  });

  var initial = new URLSearchParams(window.location.search).get('q');
  if (initial) { input.value = initial; show(initial); }
})();
