/* Shared English reference dictionary, with device language and native updates. */
const webI18n = (() => {
  let language;
  const normalize = value => /^zh(?:-|$)/i.test(value ?? '') ? 'zh-CN' : 'en';
  const t = key => window.webTranslations[language]?.[key] ?? window.webTranslations.en[key] ?? key;
  function apply(value) {
    language = normalize(value);
    document.documentElement.lang = language;
    document.querySelectorAll('[data-i18n]').forEach(element => {
      element.textContent = t(element.dataset.i18n);
    });
    document.querySelectorAll('[data-i18n-placeholder]').forEach(element => {
      element.placeholder = t(element.dataset.i18nPlaceholder);
    });
  }
  function setText(element, key) {
    element.dataset.i18n = key;
    element.textContent = t(key);
  }
  apply(navigator.language);
  interpreter.onMessage(({key, data}) => {
    if (key === 'locale.changed') apply(data.lang);
  });
  return {t, apply, setText};
})();
