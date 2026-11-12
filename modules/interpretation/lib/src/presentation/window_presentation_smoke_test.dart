import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:interpreter_webview/interpreter_webview.dart';

/// Opt-in integration test: exercises real JS, Flutter and Win32 state changes.
Future<void> runWindowPresentationSmokeTest(WebBridgeSession session) async {
  if (!kDebugMode ||
      !const bool.fromEnvironment('WINDOW_PRESENTATION_SMOKE_TEST'))
    return;
  const script = r'''
  (async () => {
    const check = (condition, message) => { if (!condition) throw new Error(message); };
    const call = (name, ...args) => window.flutter_inappwebview.callHandler(name, ...args);
    const getState = async () => {
      const reply = await call('windowBridge', {key:'window.getState'});
      check(reply.ok, 'getState failed'); return reply.result;
    };
    const initial = await getState();
    const initialViewport = {width:innerWidth,height:innerHeight};
    const token = String(Math.random());
    window.__windowPresentationToken = token;
    let switches = 0;
    const geometrySamples = [];
    const verifyCorner = async (label) => {
      // Include delayed samples: a synchronous SetWindowPos success is not
      // sufficient if Flutter or a follow-up JS message later moves the HWND.
      for (const delay of [0, 150, 500]) {
        if (delay) await new Promise(resolve => setTimeout(resolve, delay));
        const state = await getState();
        const g = state.debugGeometry;
        check(g && g.dpi > 0, 'missing native geometry diagnostics');
        const expected = Math.round(24 * g.dpi / 96);
        const sample = {label, delay, x:state.x, y:state.y, width:state.width, height:state.height,
          ...g, expected, topGap:state.y-g.workTop, rightGap:g.workRight-state.x-state.width};
        geometrySamples.push(sample);
        check(Math.abs(sample.topGap-expected) <= 1 && Math.abs(sample.rightGap-expected) <= 1,
          'floating corner mismatch: ' + JSON.stringify(sample));
      }
    };
    for (const pinned of [false, true]) {
      const pin = await call('interpreterSetPinned', pinned);
      check(pin.alwaysOnTop === pinned, 'pin boolean');
      const savedNormal = await getState();
      for (const size of [[360,360], [420,240]]) {
        const state = await call('interpreterSetWindowSize', {width:size[0],height:size[1],mode:'floating'});
        check(state.mode === 'floating' && state.alwaysOnTop && !state.titleBarVisible && !state.resizable, 'floating chrome');
        check(state.clientWidth === size[0] && state.clientHeight === size[1], 'floating client size');
        if (size[0] === 360) await verifyCorner('normal-to-floating');
        const until = Date.now() + 5000;
        while (window.innerWidth !== size[0] && Date.now() < until) await new Promise(resolve => setTimeout(resolve, 30));
        check(window.innerWidth === size[0], 'web viewport width');
        switches++;
      }
      const fixed = await call('interpreterSetWindowSize', {width:360,height:360,mode:'floating',resizable:false});
      check(!fixed.resizable, 'explicit fixed floating size');
      check((await call('interpreterSetPinned', false)).alwaysOnTop === false, 'explicit unpin while floating');
      const normal = await call('interpreterSetWindowSize', {mode:'normal',resizable:false});
      check(normal.titleBarVisible && normal.resizable && normal.mode === 'normal', 'normal chrome');
      check(normal.alwaysOnTop === pinned, 'restore original normal pin');
      check(normal.x === savedNormal.x && normal.y === savedNormal.y &&
        normal.width === savedNormal.width && normal.height === savedNormal.height, 'restore normal placement: ' + JSON.stringify({savedNormal,normal}));
      check(window.__windowPresentationToken === token, 'document survived resize');
      const normalAgain = await call('interpreterSetWindowSize', {resizable:false});
      check(normalAgain.mode === 'normal' && normalAgain.resizable && normalAgain.titleBarVisible,
        'normal always resizable even when false is sent without mode');
      check(normalAgain.x === normal.x && normalAgain.y === normal.y &&
        normalAgain.width === normal.width && normalAgain.height === normal.height, 'normal false is geometry no-op');
      switches++;
    }
    const partialBase = await getState();
    const empty = await call('interpreterSetWindowSize', {});
    check(empty.width === partialBase.width && empty.height === partialBase.height && empty.mode === partialBase.mode, 'empty update');
    await call('interpreterSetWindowSize', {mode:'floating'});
    const fixed = await call('interpreterSetWindowSize', {resizable:false});
    check(fixed.mode === 'floating' && !fixed.resizable, 'resizable-only update');
    const wide = await call('interpreterSetWindowSize', {width:410});
    check(wide.mode === 'floating' && !wide.resizable && wide.clientWidth === 410 && wide.clientHeight === fixed.clientHeight, 'width-only update');
    const unpinned = await call('interpreterSetPinned', false);
    check(!unpinned.alwaysOnTop, 'unpin partial base');
    const tall = await call('interpreterSetWindowSize', {height:310,resizable:true});
    check(tall.mode === 'floating' && tall.resizable && !tall.alwaysOnTop && tall.clientWidth === 410 && tall.clientHeight === 310, 'height update preserves pin');
    const restored = await call('interpreterSetWindowSize', {mode:'normal',height:510});
    check(restored.x === partialBase.x && restored.y === partialBase.y && restored.width === partialBase.width && restored.viewportHeight === 510, 'normal restore with explicit viewport height');
    await call('interpreterSetWindowSize', {mode:'floating',width:360,height:360});
    const positioned = await call('interpreterSetWindowSize', {mode:'normal',x:restored.x + 10});
    check(positioned.x === restored.x + 10 && positioned.y === restored.y &&
      positioned.width === restored.width && positioned.height === restored.height, 'explicit x overrides cached normal position');
    const moved = await call('interpreterSetWindowSize', {y:positioned.y + 10});
    check(moved.mode === 'normal' && moved.x === positioned.x && moved.y === positioned.y + 10, 'position-only update');
    const reportedSequence = [];
    for (const mode of ['normal','floating','normal','floating','normal']) {
      const width = mode === 'normal' ? 933 : 360;
      const height = mode === 'normal' ? 210 : 249;
      const state = await call('interpreterSetWindowSize', {width,height,mode});
      check(state.mode === mode && state.viewportWidth === width && state.viewportHeight === height,
        'reported sequence size: ' + JSON.stringify(state));
      if (mode === 'normal') check(state.titleBarVisible && state.resizable, 'reported normal controls');
      reportedSequence.push({mode:state.mode,width:state.viewportWidth,height:state.viewportHeight,
        titleBarVisible:state.titleBarVisible,resizable:state.resizable});
    }
    const waitViewport = async (width,height) => {
      const until = Date.now()+5000;
      while ((innerWidth !== width || innerHeight !== height) && Date.now()<until)
        await new Promise(resolve=>setTimeout(resolve,30));
      check(innerWidth === width && innerHeight === height,
        'viewport mismatch: ' + JSON.stringify({expected:[width,height],actual:[innerWidth,innerHeight]}));
    };
    await call('interpreterSetWindowSize', {width:880,height:683,mode:'normal'});
    await waitViewport(880,683);
    const viewportCycles = [];
    for (let cycle=0; cycle<12; cycle++) {
      // Exactly the business flow: save the page's own viewport and send it
      // back as the normal size after returning from a fixed floating window.
      const cached = {width:innerWidth,height:innerHeight};
      await call('interpreterSetWindowSize', {mode:'floating',width:360,height:249});
      await waitViewport(360,249);
      const restored = await call('interpreterSetWindowSize', {mode:'normal',...cached});
      check(innerWidth === 880 && innerHeight === 683,
        'bridge replied before the actual browser viewport settled: ' + innerWidth + 'x' + innerHeight);
      await waitViewport(880,683);
      check(restored.resizable && restored.titleBarVisible, 'cycle normal controls');
      viewportCycles.push({cycle,width:innerWidth,height:innerHeight,clientHeight:restored.clientHeight});
    }
    const variedSizes = [];
    for (const [width,height] of [[949,249],[1873,849],[880,407],[672,142]]) {
      await call('interpreterSetWindowSize', {mode:'floating',width:360,height:249});
      const state = await call('interpreterSetWindowSize', {mode:'normal',width,height});
      await waitViewport(width,height);
      check(state.resizable && state.titleBarVisible, 'varied normal controls');
      variedSizes.push({width:innerWidth,height:innerHeight});
    }
    await call('interpreterSetWindowSize', {mode:'normal',...initialViewport});
    await call('interpreterSetPinned', initial.alwaysOnTop);
    return {passed:true,switches,geometrySamples,reportedSequence,viewportCycles,variedSizes};
  })().catch(error => ({passed:false,error:String(error),stack:error.stack}))
  ''';
  try {
    final report = await session.callJsFunction('eval', arguments: [script]);
    debugPrint('WINDOW_PRESENTATION_SMOKE_TEST: ${jsonEncode(report)}');
  } catch (error, stack) {
    debugPrint('WINDOW_PRESENTATION_SMOKE_TEST_FAILED: $error\n$stack');
  } finally {
    await const MethodChannel(
      'interpreter/windows',
    ).invokeMethod<void>('debug.exitApplication');
  }
}
