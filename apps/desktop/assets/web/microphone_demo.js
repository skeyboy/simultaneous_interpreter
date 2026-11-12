(() => {
  'use strict';
  const startButton = document.querySelector('#microphone-start');
  const stopButton = document.querySelector('#microphone-stop');
  const verifyButton = document.querySelector('#microphone-verify');
  const status = document.querySelector('#microphone-status');
  const output = document.querySelector('#microphone-output');
  const meter = document.querySelector('#microphone-level');
  let generation = 0, stream, audioContext, timer, frame, pending = false;
  let report = {}, finishVerification;
  const show = () => { delete output.dataset.i18n; output.textContent = JSON.stringify(report, null, 2); };
  const controls = busy => {
    startButton.disabled = verifyButton.disabled = busy;
    stopButton.disabled = !busy;
  };
  function stop(reason = webI18n.t('userStopped')) {
    generation++;
    clearTimeout(timer);
    cancelAnimationFrame(frame);
    const tracks = stream?.getTracks() ?? [];
    tracks.forEach(track => track.stop());
    stream = null;
    if (audioContext) audioContext.close().catch(() => {});
    audioContext = null;
    pending = false;
    meter.value = 0;
    report = {...report, stopped: tracks.length > 0 && tracks.every(t => t.readyState === 'ended'), reason};
    report.passed = report.audioTracks > 0 && report.live === true && report.stopped === true;
    webI18n.setText(status, report.passed ? 'microphonePassed' : 'microphoneStopped');
    controls(false);
    show();
    finishVerification?.(report);
    finishVerification = null;
    return report;
  }
  async function start(automatic = false) {
    if (pending || stream) return {passed: false, error: 'BUSY'};
    const ticket = ++generation;
    pending = true;
    controls(true);
    report = {secureContext: window.isSecureContext, mediaDevices: !!navigator.mediaDevices?.getUserMedia};
    webI18n.setText(status, 'microphoneRequesting');
    show();
    let timeout;
    try {
      if (!report.secureContext || !report.mediaDevices) {
        throw Object.assign(new Error(webI18n.t('insecureContext')), {name: 'InsecureContext'});
      }
      // Late grants after cancellation/timeout must release their tracks too.
      const request = navigator.mediaDevices.getUserMedia({audio: true, video: false}).then(value => {
        if (ticket !== generation) value.getTracks().forEach(t => t.stop());
        return value;
      });
      const acquired = await Promise.race([request, new Promise((_, reject) => {
        timeout = setTimeout(() => reject(Object.assign(new Error(webI18n.t('permissionTimeout')), {name: 'TimeoutError'})), 70000);
      })]);
      clearTimeout(timeout);
      if (ticket !== generation) return {passed: false, error: 'CANCELLED'};
      stream = acquired;
      pending = false;
      const tracks = stream.getAudioTracks();
      report = {...report, audioTracks: tracks.length, live: tracks.length > 0 && tracks.every(t => t.readyState === 'live'),
        devices: tracks.map(t => ({label: t.label, enabled: t.enabled, muted: t.muted, settings: {
          sampleRate: t.getSettings().sampleRate, channelCount: t.getSettings().channelCount,
        }}))};
      tracks.forEach(t => t.addEventListener('ended', () => { if (ticket === generation) stop(webI18n.t('deviceDisconnected')); }, {once: true}));
      webI18n.setText(status, 'microphoneActive');
      show();
      timer = setTimeout(() => stop(automatic ? webI18n.t('verificationComplete') : webI18n.t('checkComplete')), automatic ? 2000 : 30000);
      try {
        audioContext = new AudioContext();
        const source = audioContext.createMediaStreamSource(stream);
        const analyser = audioContext.createAnalyser();
        analyser.fftSize = 512;
        source.connect(analyser); // No connection to speakers.
        const data = new Float32Array(analyser.fftSize);
        const update = () => {
          if (ticket !== generation) return;
          analyser.getFloatTimeDomainData(data);
          meter.value = Math.min(1, Math.sqrt(data.reduce((sum, v) => sum + v * v, 0) / data.length) * 5);
          frame = requestAnimationFrame(update);
        };
        audioContext.resume().catch(() => {});
        update();
      } catch (_) { webI18n.setText(status, 'levelUnavailable'); }
      if (automatic) return await new Promise(resolve => { finishVerification = resolve; });
      return report;
    } catch (error) {
      clearTimeout(timeout);
      if (ticket !== generation) return {passed: false, error: 'CANCELLED'};
      generation++;
      pending = false;
      const hints = {
        NotAllowedError: webI18n.t('permissionDenied'),
        NotFoundError: webI18n.t('deviceMissing'),
        NotReadableError: webI18n.t('deviceUnreadable'),
      };
      report = {...report, passed: false, error: error.name, message: error.message, hint: hints[error.name]};
      webI18n.setText(status, 'microphoneFailed');
      controls(false);
      show();
      return report;
    }
  }
  startButton.onclick = () => start();
  stopButton.onclick = () => stop();
  verifyButton.onclick = () => start(true);
  window.addEventListener('pagehide', () => stop(webI18n.t('pageHidden')));
  window.microphoneDemo = {start, stop, verify: () => start(true), getReport: () => ({...report})};
})();
