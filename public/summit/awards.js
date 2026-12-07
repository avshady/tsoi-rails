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
  // Large photos are resized in the browser first, so uploads stay small and
  // finish quickly even on slow connections.
  const upload = form.querySelector('.awards-upload');
  const input = document.getElementById('award-evidence-files');
  const button = form.querySelector('button[type="submit"]');
  let pending = 0;
  if (upload && input && 'DataTransfer' in window) {
    const maxFiles = Number(upload.dataset.maxFiles);
    const maxBytes = Number(upload.dataset.maxBytes);
    const list = upload.querySelector('.awards-filelist');
    const message = upload.querySelector('.awards-upload-error');
    const dropzone = upload.querySelector('.awards-dropzone');
    const okType = file => /^image\/(jpeg|png|webp|heic|heif)$/.test(file.type) || file.type === 'application/pdf' || /\.(heic|heif)$/i.test(file.name);
    const size = bytes => bytes >= 1048576 ? `${(bytes / 1048576).toFixed(1)} MB` : `${Math.max(1, Math.round(bytes / 1024))} KB`;
    const RESIZE_OVER = 800 * 1024;  // photos bigger than this get resized
    const MAX_SIDE = 2400;           // longest side after resizing, in pixels
    let files = [];
    let problems = [];

    // Re-encode a large JPEG/PNG/WebP as a JPEG no wider or taller than MAX_SIDE.
    // Anything the browser can't decode (e.g. HEIC outside Safari) is sent as it is.
    const shrink = async file => {
      if (!/^image\/(jpeg|png|webp)$/.test(file.type) || file.size <= RESIZE_OVER || !('createImageBitmap' in window)) return file;
      try {
        const bitmap = await createImageBitmap(file, { imageOrientation: 'from-image' });
        const scale = Math.min(1, MAX_SIDE / Math.max(bitmap.width, bitmap.height));
        const canvas = document.createElement('canvas');
        canvas.width = Math.round(bitmap.width * scale);
        canvas.height = Math.round(bitmap.height * scale);
        const ctx = canvas.getContext('2d');
        ctx.fillStyle = '#fff';
        ctx.fillRect(0, 0, canvas.width, canvas.height);
        ctx.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
        bitmap.close?.();
        const blob = await new Promise(resolve => canvas.toBlob(resolve, 'image/jpeg', 0.85));
        if (!blob || blob.size >= file.size) return file;
        return new File([blob], file.name.replace(/\.(png|webp|jpe?g)$/i, '') + '.jpg', { type: 'image/jpeg', lastModified: file.lastModified });
      } catch {
        return file;
      }
    };

    const render = () => {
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
        remove.addEventListener('click', () => { files.splice(index, 1); problems = []; render(); });
        item.append(name, meta, remove);
        return item;
      }));
      if (pending > 0) {
        const item = document.createElement('li');
        item.className = 'is-working';
        item.textContent = `Preparing ${pending} photo${pending === 1 ? '' : 's'}…`;
        list.append(item);
      }
      message.hidden = problems.length === 0;
      message.textContent = problems.join(' ');
      upload.classList.toggle('has-files', files.length > 0);
    };

    const add = async incoming => {
      problems = [];
      const accepted = [];
      for (const file of incoming) {
        if (files.some(f => f.name === file.name && f.size === file.size)) continue;
        if (!okType(file)) { problems.push(`“${file.name}” isn't a photo or PDF.`); continue; }
        if (files.length + accepted.length >= maxFiles) { problems.push(`You can add up to ${maxFiles} files.`); break; }
        accepted.push(file);
      }
      pending += accepted.length;
      render();
      const prepared = await Promise.all(accepted.map(shrink));
      pending -= accepted.length;
      for (const file of prepared) {
        if (file.size > maxBytes) problems.push(`“${file.name}” is ${size(file.size)}; the limit is ${size(maxBytes)} per file.`);
        else files.push(file);
      }
      render();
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

  // Send the form in the background so we can show upload progress, and so a
  // problem (a missing field, a dropped connection) never loses the files.
  const status = document.createElement('p');
  status.className = 'awards-submit-status';
  status.setAttribute('role', 'status');
  status.hidden = true;
  button?.after(status);
  const label = button?.textContent;

  const setBusy = (busy, text) => {
    if (!button) return;
    button.disabled = busy;
    button.textContent = busy ? text : label;
  };
  const showStatus = (text, isError) => {
    status.hidden = !text;
    status.textContent = text || '';
    status.classList.toggle('is-error', !!isError);
  };
  const showErrors = html => {
    form.querySelector('.awards-errors')?.remove();
    const errors = new DOMParser().parseFromString(html, 'text/html').querySelector('.awards-errors');
    if (!errors) return false;
    errors.querySelector('.awards-upload-reattach')?.remove();
    form.prepend(document.importNode(errors, true));
    const shown = form.querySelector('.awards-errors');
    shown.scrollIntoView({ block: 'center' });
    shown.focus({ preventScroll: true });
    return true;
  };

  form.addEventListener('submit', event => {
    if (!button || !form.checkValidity()) return;
    if (pending > 0) {
      event.preventDefault();
      showStatus('Still preparing your photos. Please wait a moment and submit again.', true);
      return;
    }
    if (!('XMLHttpRequest' in window) || !('FormData' in window)) {
      setBusy(true, button.dataset.busyLabel || 'Sending…');
      return;
    }
    event.preventDefault();
    const xhr = new XMLHttpRequest();
    xhr.open('POST', form.action);
    xhr.setRequestHeader('X-Requested-With', 'XMLHttpRequest');
    xhr.setRequestHeader('Accept', 'application/json, text/html');
    xhr.timeout = 15 * 60 * 1000;
    xhr.upload.addEventListener('progress', e => {
      if (!e.lengthComputable) return;
      const pct = Math.min(99, Math.round((e.loaded / e.total) * 100));
      setBusy(true, `Uploading… ${pct}%`);
      showStatus(`Uploading ${(e.loaded / 1048576).toFixed(1)} of ${(e.total / 1048576).toFixed(1)} MB. Please keep this page open.`);
    });
    xhr.upload.addEventListener('load', () => { setBusy(true, 'Saving…'); showStatus('Upload complete, saving your nomination…'); });
    const failed = text => { setBusy(false); showStatus(text, true); };
    xhr.addEventListener('error', () => failed('The upload was interrupted. Please check your internet connection and submit again; your details and files are still here.'));
    xhr.addEventListener('timeout', () => failed('The upload took too long. Please try again on a faster connection, or with fewer files.'));
    xhr.addEventListener('load', () => {
      const type = xhr.getResponseHeader('Content-Type') || '';
      if (type.includes('application/json')) {
        let data = {};
        try { data = JSON.parse(xhr.responseText); } catch {}
        if (data.location) { window.location.assign(data.location); return; }
        failed(data.error || 'Something went wrong. Please try again.');
      } else if (xhr.status === 422 && showErrors(xhr.responseText)) {
        setBusy(false);
        showStatus('');
      } else {
        failed(`Something went wrong (error ${xhr.status}). Please try again in a minute; your details and files are still here.`);
      }
    });
    setBusy(true, 'Uploading… 0%');
    showStatus('Starting upload…');
    xhr.send(new FormData(form));
  });
  // Coming back with the browser's Back button shouldn't leave the button stuck.
  window.addEventListener('pageshow', () => setBusy(false));

  // After a failed submission, bring the visitor straight to the errors.
  const errors = form.querySelector('.awards-errors');
  if (errors) {
    errors.scrollIntoView({ block: 'center' });
    errors.focus({ preventScroll: true });
  }
})();
