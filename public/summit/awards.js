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

  // After a failed submission, bring the visitor straight to the errors.
  const errors = form.querySelector('.awards-errors');
  if (errors) {
    errors.scrollIntoView({ block: 'center' });
    errors.focus({ preventScroll: true });
  }
})();
