// The player: WebCodecs decodes, Web Audio plays, one clock decides when.
// notes/205-why-webcodecs-not-webrtc-or-mse.md · notes/303-av-sync.md ·
// notes/305-backpressure-and-keyframes.md
(function (root) {
  'use strict';

  const LATE_DROP_MS = 500;   // a frame this late means we've lost our place
  const MAX_QUEUE = 4;        // decoder backlog that means we can't keep up

  /**
   * canvas       where pictures go
   * clock        a CouchviewClock
   * askKeyFrame  () => void — tell the Mac we need a fresh start
   */
  function createPlayer(canvas, clock, askKeyFrame) {
    const ctx2d = canvas.getContext('2d', { alpha: false, desynchronized: true });
    let decoder = null;
    let config = null;
    let needKey = true;
    let frames = [];           // decoded, waiting for their time: VideoFrame[]
    let audio = null;          // AudioContext
    let nextAudio = 0;         // context time where the last scheduled chunk ends
    let running = false;
    let raf = 0;
    const stats = { received: 0, keys: 0, behind: 0, decoded: 0, shown: 0, dropped: 0, audioLate: 0, bytes: 0, width: 0, height: 0 };

    function now() { return performance.now(); }

    // ---- video ------------------------------------------------------------

    function makeDecoder() {
      if (decoder && decoder.state !== 'closed') { try { decoder.close(); } catch (_) {} }
      decoder = new VideoDecoder({
        output: onFrame,
        error: (e) => { console.warn('decoder error', e); restartDecoder(); },
      });
      if (config) decoder.configure(config);
      needKey = true;
    }

    function restartDecoder() {
      dropFrames();
      makeDecoder();
      askKeyFrame();
    }

    function configure(msg) {
      const next = { codec: msg.codec, description: msg.description, optimizeForLatency: true };
      const same = config && config.codec === next.codec && sameBytes(config.description, next.description);
      config = next;
      if (canvas.width !== msg.width || canvas.height !== msg.height) {
        canvas.width = msg.width;
        canvas.height = msg.height;
      }
      stats.width = msg.width; stats.height = msg.height;
      if (!decoder || decoder.state === 'closed') makeDecoder();
      else if (!same) { decoder.configure(config); needKey = true; }
    }

    function sameBytes(a, b) {
      if (!a || !b || a.length !== b.length) return false;
      for (let i = 0; i < a.length; i++) if (a[i] !== b[i]) return false;
      return true;
    }

    function video(msg, arrival) {
      stats.bytes += msg.data.length;
      stats.received++;
      if (msg.key) stats.keys++;
      clock.observe(msg.pts / 1000, arrival);
      if (!decoder || decoder.state !== 'configured') return;
      const due = clock.playAt(msg.pts / 1000);
      const behind = decoder.decodeQueueSize > MAX_QUEUE || (due !== null && arrival - due > LATE_DROP_MS);
      if (behind && !needKey && !msg.key) {
        // Deltas only make sense on top of what came before: once behind, drop
        // everything up to a fresh keyframe (the Mac makes one on request).
        needKey = true;
        stats.behind++;
        askKeyFrame();
      }
      if (needKey && !msg.key) { stats.dropped++; return; }
      needKey = false;
      try {
        decoder.decode(new EncodedVideoChunk({
          type: msg.key ? 'key' : 'delta', timestamp: msg.pts, data: msg.data,
        }));
      } catch (e) {
        console.warn('decode threw', e);
        restartDecoder();
      }
    }

    function onFrame(frame) {
      stats.decoded++;
      const due = clock.playAt(frame.timestamp / 1000);
      if (due !== null && due < now()) clock.noteLate(now());
      frames.push(frame);
      // Never hold on to many frames: they are GPU memory.
      while (frames.length > 8) { frames.shift().close(); stats.dropped++; }
    }

    function dropFrames() {
      for (const f of frames) f.close();
      frames = [];
    }

    function draw() {
      if (!running) return;
      raf = requestAnimationFrame(draw);
      const t = now();
      clock.tick(t);
      // Show the newest frame whose time has come; close the ones it overtook.
      let pick = -1;
      for (let i = 0; i < frames.length; i++) {
        const due = clock.playAt(frames[i].timestamp / 1000);
        if (due !== null && due <= t) pick = i;
      }
      if (pick < 0) return;
      const f = frames[pick];
      for (let i = 0; i < pick; i++) { frames[i].close(); stats.dropped++; }
      frames = frames.slice(pick + 1);
      ctx2d.drawImage(f, 0, 0, canvas.width, canvas.height);
      f.close();
      stats.shown++;
    }

    // ---- audio ------------------------------------------------------------

    /** Must be called from a user gesture (iOS rule). */
    function unlockAudio() {
      if (!audio) {
        const AC = window.AudioContext || window.webkitAudioContext;
        if (!AC) return;
        audio = new AC({ sampleRate: 48000, latencyHint: 'interactive' });
      }
      if (audio.state !== 'running') audio.resume();
    }

    /** performance.now() ms → AudioContext seconds, output latency included. */
    function toContextTime(ms) {
      if (audio.getOutputTimestamp) {
        const ts = audio.getOutputTimestamp();
        if (ts.performanceTime) return ts.contextTime + (ms - ts.performanceTime) / 1000;
      }
      const lat = audio.outputLatency || audio.baseLatency || 0;
      return audio.currentTime + (ms - now()) / 1000 - lat;
    }

    function audioChunk(msg, arrival) {
      clock.observe(msg.pts / 1000, arrival);
      if (!audio || audio.state !== 'running') return;
      const due = clock.playAt(msg.pts / 1000);
      if (due === null) return;
      let when = toContextTime(due);
      const duration = msg.frames / msg.rate;
      // Butt chunks together when they're close, so there's no click between them.
      if (Math.abs(when - nextAudio) < 0.02) when = nextAudio;
      if (when < audio.currentTime + 0.003) {
        stats.audioLate++;
        clock.noteLate(now());
        return;
      }
      const buf = audio.createBuffer(msg.channels, msg.frames, msg.rate);
      for (let c = 0; c < msg.channels; c++) {
        const out = buf.getChannelData(c);
        for (let i = 0; i < msg.frames; i++) out[i] = msg.pcm[i * msg.channels + c] / 32768;
      }
      const src = audio.createBufferSource();
      src.buffer = buf;
      src.connect(audio.destination);
      src.start(when);
      nextAudio = when + duration;
    }

    // ---- lifecycle --------------------------------------------------------

    function start() {
      if (running) return;
      running = true;
      raf = requestAnimationFrame(draw);
    }

    function stop() {
      running = false;
      cancelAnimationFrame(raf);
      dropFrames();
      if (decoder && decoder.state !== 'closed') { try { decoder.close(); } catch (_) {} }
      decoder = null;
      config = null;
      needKey = true;
      nextAudio = 0;
      clock.reset();
    }

    function suspendAudio() { if (audio && audio.state === 'running') audio.suspend(); }

    function handle(msg, arrival) {
      if (msg.kind === 'config') configure(msg);
      else if (msg.kind === 'video') video(msg, arrival);
      else if (msg.kind === 'audio') audioChunk(msg, arrival);
    }

    return {
      handle, start, stop, unlockAudio, suspendAudio, stats,
      get audioState() { return audio ? audio.state : 'none'; },
    };
  }

  root.CouchviewPlayer = { createPlayer };
})(window);
