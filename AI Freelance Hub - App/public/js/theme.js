// dark mode button
(function () {
  var root = document.documentElement;
  var btn = document.getElementById('theme-btn');
  if (!btn) return;

  function update(mode) {
    root.classList.add('theme-anim');
    root.dataset.mode = mode;
    btn.setAttribute('aria-label', mode === 'dark' ? 'Switch to light mode' : 'Switch to dark mode');
    setTimeout(function () { root.classList.remove('theme-anim'); }, 400);
  }

  update(root.dataset.mode || 'light');

  btn.addEventListener('click', function () {
    var mode = root.dataset.mode === 'dark' ? 'light' : 'dark';
    try { localStorage.setItem('mode', mode); } catch (e) { }
    update(mode);
  });

  // follow the computer setting if nothing is saved
  window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', function (e) {
    var saved = null;
    try { saved = localStorage.getItem('mode'); } catch (err) { }
    if (!saved) update(e.matches ? 'dark' : 'light');
  });
})();
