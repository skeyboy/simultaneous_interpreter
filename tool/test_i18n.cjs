const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const en = JSON.parse(fs.readFileSync('modules/localization/lib/i18n/en.i18n.json'));
const zh = JSON.parse(fs.readFileSync('modules/localization/lib/i18n/zh_CN.i18n.json'));
function compare(reference, translation, prefix = '') {
  assert.deepEqual(Object.keys(translation).sort(), Object.keys(reference).sort(), prefix);
  for (const [key, value] of Object.entries(reference)) {
    const name = `${prefix}.${key}`;
    if (typeof value === 'object') compare(value, translation[key], name);
    else {
      assert.ok(translation[key].trim(), name);
      const parameters = text => (text.match(/\$\w+/g) ?? []).sort();
      assert.deepEqual(parameters(translation[key]), parameters(value), name);
    }
  }
}
compare(en, zh);
for (const file of fs.readdirSync('modules/localization/lib/i18n').filter(file => file.endsWith('.i18n.json'))) {
  const translation = JSON.parse(fs.readFileSync(`modules/localization/lib/i18n/${file}`, 'utf8'));
  compare(en, translation, file);
  assert.ok(translation.microphonePermission.request.includes('$origin'), file);
}
let listener;
const title = {dataset: {i18n: 'heading'}};
const status = {dataset: {i18n: 'bridgeWaiting'}};
const input = {dataset: {i18nPlaceholder: 'keep'}};
const document = {documentElement: {}, querySelectorAll(selector) {
  return selector === '[data-i18n]' ? [title, status] : [input];
}};
const context = vm.createContext({window: {}, document, navigator: {language: 'ja-JP'},
  interpreter: {onMessage(callback) { listener = callback; }}});
vm.runInContext(fs.readFileSync('apps/desktop/assets/web/locales.g.js', 'utf8'), context);
assert.deepEqual(JSON.parse(JSON.stringify(context.window.webTranslations)), {en: en.web, 'zh-CN': zh.web});
vm.runInContext(fs.readFileSync('apps/desktop/assets/web/i18n.js', 'utf8'), context);
assert.equal(document.documentElement.lang, 'en');
assert.equal(title.textContent, en.web.heading);
vm.runInContext("webI18n.setText(document.querySelectorAll('[data-i18n]')[1], 'bridgeReady')", context);
listener({key: 'locale.changed', data: {lang: 'zh-CN'}});
assert.equal(title.textContent, zh.web.heading);
assert.equal(status.textContent, zh.web.bridgeReady);
assert.equal(input.placeholder, zh.web.keep);
listener({key: 'locale.changed', data: {lang: 'en'}});
assert.equal(status.textContent, en.web.bridgeReady);
// Missing translations fall back to the English reference.
delete context.window.webTranslations['zh-CN'].heading;
listener({key: 'locale.changed', data: {lang: 'zh-CN'}});
assert.equal(title.textContent, en.web.heading);
const html = fs.readFileSync('apps/desktop/assets/web/index.html', 'utf8');
for (const [, key] of html.matchAll(/data-i18n(?:-placeholder)?="([^"]+)"/g)) {
  assert.ok(en.web[key], `Unknown HTML key: ${key}`);
}
console.log('i18n: key parity, interpolation, generated resources, fallback and live switching passed');
