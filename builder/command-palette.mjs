/** A searchable list of everything the studio can do. getCommands runs on each
 * open, so entries always reflect the current scene. */
export function createCommandPalette(dialog, getCommands) {
  const input = dialog.querySelector('input'), list = dialog.querySelector('[role=listbox]');
  let commands = [], shown = [], active = 0;
  function score(command, words) {
    const label = command.label.toLowerCase(), text = `${label} ${command.group} ${command.keywords || ''}`.toLowerCase();
    if (!words.every(word => text.includes(word))) return -1;
    return label.startsWith(words[0] || '') ? 2 : words.every(word => label.includes(word)) ? 1 : 0;
  }
  function render() {
    const words = input.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
    shown = commands.map((command, order) => ({ command, order, score: score(command, words) }))
      .filter(item => item.score >= 0).sort((a, b) => words.length ? b.score - a.score || a.order - b.order : a.order - b.order)
      .slice(0, 60).map(item => item.command);
    active = 0;
    list.replaceChildren(...shown.map((command, index) => {
      const option = document.createElement('div');
      option.id = `command-${index}`; option.className = 'command-option'; option.setAttribute('role', 'option'); option.dataset.index = index;
      const label = document.createElement('span'), group = document.createElement('small');
      label.textContent = command.label; group.textContent = command.shortcut || command.group;
      option.append(label, group);
      return option;
    }));
    if (!shown.length) { const empty = document.createElement('p'); empty.className = 'command-empty'; empty.textContent = 'Nothing matches. Try a shape, a template or an action.'; list.append(empty); }
    highlight();
  }
  function highlight() {
    [...list.children].forEach((option, index) => { if (option.role === 'option' || option.dataset.index) option.setAttribute('aria-selected', String(index === active)); });
    if (shown.length) { input.setAttribute('aria-activedescendant', `command-${active}`); list.children[active].scrollIntoView({ block: 'nearest' }); }
    else input.removeAttribute('aria-activedescendant');
  }
  function run(index) { const command = shown[index]; if (!command) return; dialog.close(); command.run(); }
  input.addEventListener('input', render);
  input.addEventListener('keydown', event => {
    if (['ArrowDown', 'ArrowUp'].includes(event.key)) {
      event.preventDefault();
      if (shown.length) { active = (active + (event.key === 'ArrowDown' ? 1 : shown.length - 1)) % shown.length; highlight(); }
    } else if (event.key === 'Enter') { event.preventDefault(); run(active); }
  });
  list.addEventListener('click', event => { const option = event.target.closest('[data-index]'); if (option) run(Number(option.dataset.index)); });
  return { open() { commands = getCommands(); input.value = ''; render(); dialog.showModal(); input.focus(); } };
}
