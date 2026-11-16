/// Keep the Flutter underlay in step with the page, including remote pages.
const webBackgroundHandlerName = '__interpreterWebBackground';
const webBackgroundScript = r'''
(() => {
  if (window !== window.top || window.__interpreterBackgroundInstalled) return;
  window.__interpreterBackgroundInstalled = true;
  let lastColor;
  let root;
  let body;
  let viewportStyle;
  const observer = new MutationObserver(sync);
  function sync() {
    if (document.documentElement && root !== document.documentElement) {
      root = document.documentElement;
      observer.observe(root, {attributes: true, attributeFilter: ['class', 'style'], childList: true});
    }
    if (!document.body) return;
    if (!viewportStyle) {
      viewportStyle = document.createElement('style');
      // Only the known desktop app shell uses this selector. Mobile browsers
      // never receive this Windows-only script or lose their --vh workaround.
      viewportStyle.textContent = 'html,body{min-height:100%;}' +
        '#contain.contain{height:100vh!important;height:100dvh!important;}' + `
        /* Transparent tracks reveal each scroller's own panel background.
           Keep hidden scrollbars hidden; never override width:none/display. */
        @media (forced-colors: none) {
          @supports not selector(::-webkit-scrollbar) {
            :root, * {
              scrollbar-color: var(--interpreter-scrollbar-thumb) transparent !important;
              scrollbar-width: thin;
            }
          }
          @supports selector(::-webkit-scrollbar) {
            /* Non-auto standard colors disable WebKit scrollbar styling in
               Chromium, including page rules that intentionally hide bars. */
            :root, * { scrollbar-color: auto !important; }
            ::-webkit-scrollbar-track,
            ::-webkit-scrollbar-track-piece,
            ::-webkit-scrollbar-corner {
              background: transparent !important;
              box-shadow: none !important;
              border-color: transparent !important;
            }
            ::-webkit-scrollbar-thumb {
              background-color: var(--interpreter-scrollbar-thumb) !important;
            }
            ::-webkit-scrollbar-thumb:hover,
            ::-webkit-scrollbar-thumb:active {
              background-color: var(--interpreter-scrollbar-hover) !important;
            }
          }
        }
      `;
      document.documentElement.appendChild(viewportStyle);
    }
    if (body !== document.body) {
      body = document.body;
      observer.observe(body, {attributes: true, attributeFilter: ['class', 'style']});
    }
    const color = getComputedStyle(body).backgroundColor;
    const channels = color.match(/^rgba?\(\s*(\d+)[, ]+\s*(\d+)[, ]+\s*(\d+)(?:\s*[,/]\s*([\d.]+))?\s*\)$/);
    // Transparent documents retain the host theme as their fallback.
    if (!channels || (channels[4] !== undefined && Number(channels[4]) !== 1)) return;
    const rgb = channels.slice(1, 4).map(Number);
    if (rgb.some(value => value > 255)) return;
    const rootStyle = document.documentElement.style;
    if (rootStyle.backgroundColor !== color) rootStyle.backgroundColor = color;
    const scheme = rgb[0] * 0.2126 + rgb[1] * 0.7152 + rgb[2] * 0.0722 < 128 ? 'dark' : 'light';
    if (rootStyle.colorScheme !== scheme) rootStyle.colorScheme = scheme;
    const thumb = scheme === 'dark' ? '#9ca3af' : '#64748b';
    const hover = scheme === 'dark' ? '#d1d5db' : '#475569';
    if (rootStyle.getPropertyValue('--interpreter-scrollbar-thumb') !== thumb) {
      rootStyle.setProperty('--interpreter-scrollbar-thumb', thumb);
      rootStyle.setProperty('--interpreter-scrollbar-hover', hover);
    }
    const value = rgb[0] * 65536 + rgb[1] * 256 + rgb[2];
    const bridge = window.flutter_inappwebview;
    if (value === lastColor || !bridge?.callHandler) return;
    lastColor = value;
    bridge.callHandler('__interpreterWebBackground', value).catch(() => { lastColor = undefined; });
  }
  // AT_DOCUMENT_START may precede even the html element's creation.
  observer.observe(document, {childList: true});
  document.addEventListener('DOMContentLoaded', sync, {once: true});
  window.addEventListener('flutterInAppWebViewPlatformReady', sync);
  window.addEventListener('load', sync, {once: true});
  sync();
})();
''';
