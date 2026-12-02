// Awards nomination form: show only the categories and fields that fit the
// chosen nomination type (school or individual).
(() => {
  const form = document.getElementById('award-nomination-form');
  if (!form) return;
  const category = document.getElementById('award-category');
  const nameLabel = form.querySelector('[data-school-label]');

  const sync = () => {
    const type = form.querySelector('input[name="award_nomination[nomination_type]"]:checked')?.value || 'School';
    form.classList.toggle('is-school', type === 'School');
    for (const group of category.querySelectorAll('optgroup')) {
      const match = group.dataset.type === type;
      group.hidden = !match;
      group.disabled = !match;
    }
    if (category.selectedOptions[0]?.parentElement?.disabled) category.value = '';
    if (nameLabel) nameLabel.textContent = type === 'School' ? nameLabel.dataset.schoolLabel : nameLabel.dataset.individualLabel;
  };

  form.addEventListener('change', event => {
    if (event.target.name === 'award_nomination[nomination_type]') sync();
  });
  sync();

  // Evidence uploads: keep files across several picks or drops, list them with
  // a remove button, and check count, size and type before anything is sent.
  const upload = form.querySelector('.awards-upload');
  const input = document.getElementById('award-evidence-files');
  if (upload && input && 'DataTransfer' in window) {
    const maxFiles = Number(upload.dataset.maxFiles);
    const maxBytes = Number(upload.dataset.maxBytes);
    const list = upload.querySelector('.awards-filelist');
    const message = upload.querySelector('.awards-upload-error');
    const dropzone = upload.querySelector('.awards-dropzone');
    const okType = file => /^image\/(jpeg|png|webp|heic|heif)$/.test(file.type) || file.type === 'application/pdf' || /\.(heic|heif)$/i.test(file.name);
    const size = bytes => bytes >= 1048576 ? `${(bytes / 1048576).toFixed(1)} MB` : `${Math.max(1, Math.round(bytes / 1024))} KB`;
    let files = [];

    const render = problems => {
      const dt = new DataTransfer();
      files.forEach(file => dt.items.add(file));
      input.files = dt.files;
      list.replaceChildren(...files.map((file, index) => {
        const item = document.createElement('li');
        const name = document.createElement('span');
        name.textContent = file.name;
        const meta = document.createElement('small');
        meta.textContent = size(file.size);
        const remove = document.createElement('button');
        remove.type = 'button';
        remove.textContent = 'Remove';
        remove.setAttribute('aria-label', `Remove ${file.name}`);
        remove.addEventListener('click', () => { files.splice(index, 1); render([]); });
        item.append(name, meta, remove);
        return item;
      }));
      message.hidden = problems.length === 0;
      message.textContent = problems.join(' ');
      upload.classList.toggle('has-files', files.length > 0);
    };

    const add = incoming => {
      const problems = [];
      for (const file of incoming) {
        if (files.some(f => f.name === file.name && f.size === file.size)) continue;
        if (!okType(file)) problems.push(`“${file.name}” isn't a photo or PDF.`);
        else if (file.size > maxBytes) problems.push(`“${file.name}” is ${size(file.size)}; the limit is ${size(maxBytes)} per file.`);
        else if (files.length >= maxFiles) { problems.push(`You can add up to ${maxFiles} files.`); break; }
        else files.push(file);
      }
      render(problems);
    };

    input.addEventListener('change', () => add([...input.files]));
    ['dragenter', 'dragover'].forEach(type => dropzone.addEventListener(type, event => {
      event.preventDefault();
      dropzone.classList.add('is-dragging');
    }));
    ['dragleave', 'drop'].forEach(type => dropzone.addEventListener(type, () => dropzone.classList.remove('is-dragging')));
    dropzone.addEventListener('drop', event => {
      event.preventDefault();
      add([...event.dataTransfer.files]);
    });
  }

  // Large uploads take a moment: show progress and stop double submissions.
  form.addEventListener('submit', () => {
    const button = form.querySelector('button[type="submit"]');
    if (!button || !form.checkValidity()) return;
    button.disabled = true;
    button.dataset.label = button.textContent;
    button.textContent = button.dataset.busyLabel || 'Sending…';
  });
  // Coming back with the browser's Back button shouldn't leave the button stuck.
  window.addEventListener('pageshow', () => {
    const button = form.querySelector('button[type="submit"]');
    if (button?.dataset.label) { button.disabled = false; button.textContent = button.dataset.label; }
  });

  // After a failed submission, bring the visitor straight to the errors.
  const errors = form.querySelector('.awards-errors');
  if (errors) {
    errors.scrollIntoView({ block: 'center' });
    errors.focus({ preventScroll: true });
  }
})();
