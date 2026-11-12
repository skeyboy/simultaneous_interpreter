/// Injected in the top-level document; leaves controls and scrolling to the page.
const windowDragHandlerName = '__interpreterWindowDrag';
const windowDragScript = r'''
(() => {
  if (window !== window.top || window.__interpreterWindowDragInstalled) return;
  window.__interpreterWindowDragInstalled = true;
  let origin = null;
  const controls = 'a,button,input,textarea,select,option,label,summary,video,audio,iframe,' +
    '[contenteditable]:not([contenteditable="false"]),[role="button"],[role="link"],' +
    '[role="slider"],[role="textbox"],[role="combobox"],[role="checkbox"],[role="switch"],' +
    '[role="menuitem"],[role="tab"],[onclick],[draggable="true"],[data-no-window-drag]';
  function blocked(event) {
    return event.composedPath().some(node => {
      if (!(node instanceof Element)) return false;
      if (node.matches(controls)) return true;
      const style = getComputedStyle(node);
      return (node.scrollHeight > node.clientHeight && /(auto|scroll|overlay)/.test(style.overflowY)) ||
        (node.scrollWidth > node.clientWidth && /(auto|scroll|overlay)/.test(style.overflowX));
    });
  }
  document.addEventListener('pointerdown', event => {
    origin = null;
    if (event.pointerType !== 'mouse' || event.button !== 0 || event.defaultPrevented || blocked(event)) return;
    origin = {id: event.pointerId, x: event.screenX, y: event.screenY};
  }, true);
  document.addEventListener('pointermove', event => {
    if (!origin || origin.id !== event.pointerId) return;
    if (!(event.buttons & 1)) { origin = null; return; }
    if (Math.hypot(event.screenX - origin.x, event.screenY - origin.y) < 6) return;
    origin = null;
    const bridge = window.flutter_inappwebview;
    if (!bridge?.callHandler) return;
    event.preventDefault();
    event.stopPropagation();
    window.getSelection()?.removeAllRanges();
    bridge.callHandler('__interpreterWindowDrag').catch(error => console.warn('Window drag failed', error));
  }, {capture: true, passive: false});
  document.addEventListener('pointerup', () => { origin = null; }, true);
  document.addEventListener('pointercancel', () => { origin = null; }, true);
  window.addEventListener('blur', () => { origin = null; });
})();
''';
