// Search, category filter and playback. Only clips on screen play; the rest stay stills.
const search = document.getElementById('search'), chips = document.getElementById('categories'), play = document.getElementById('play'), empty = document.getElementById('empty');
const sections = [...document.querySelectorAll('.category')], cards = [...document.querySelectorAll('.card')];
let category = 'all', playing = !matchMedia('(prefers-reduced-motion: reduce)').matches;
const seen = new Set();
const plain = text => text.normalize('NFKD').replace(/[\u0300-\u036f]/g, '').toLowerCase();

function show(card) {
  const image = card.querySelector('img'), source = seen.has(card) && (playing || card.matches(':hover')) ? image.dataset.gif : image.dataset.still;
  if (image.getAttribute('src') !== source) image.src = source;
}
const watcher = new IntersectionObserver(entries => {
  for (const { target, isIntersecting } of entries) { if (isIntersecting) seen.add(target); else seen.delete(target); show(target); }
}, { rootMargin: '80px' });
for (const card of cards) {
  watcher.observe(card);
  card.onmouseenter = card.onmouseleave = () => show(card);
}
function filter() {
  const words = plain(search.value).split(/\s+/).filter(Boolean);
  let total = 0;
  for (const section of sections) {
    const open = category === 'all' || section.id === category, name = plain(section.querySelector('h2').textContent);
    let shown = 0;
    for (const card of section.querySelectorAll('.card')) {
      const text = plain(card.textContent) + ' ' + name, match = open && words.every(word => text.includes(word));
      card.hidden = !match; shown += match;
    }
    section.hidden = !shown; total += shown;
  }
  empty.hidden = total > 0;
  for (const chip of chips.children) chip.setAttribute('aria-pressed', chip.dataset.category === category);
}
function choose(id) { category = sections.some(section => section.id === id) ? id : 'all'; filter(); }
search.oninput = filter;
chips.onclick = event => {
  const chip = event.target.closest('button'); if (!chip) return;
  choose(chip.dataset.category);
  history.replaceState(null, '', category === 'all' ? location.pathname : '#' + category);
  if (document.querySelector('.toolbar').getBoundingClientRect().top <= 0) document.getElementById('shapes').scrollIntoView();
};
play.onclick = () => { playing = !playing; label(); cards.forEach(show); };
function label() { play.textContent = playing ? 'Pause all' : 'Play all'; }
addEventListener('hashchange', () => choose(location.hash.slice(1)));
label(); choose(location.hash.slice(1));
