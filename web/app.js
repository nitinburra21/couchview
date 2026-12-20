// Wiring: socket, player, touch, bar. The pure parts live in wire/clock/view/touch/
// gestures.js; this file is the glue that needs a DOM. notes/116-phone-page-layout.md
(function () {
  'use strict';

  const $ = (id) => document.getElementById(id);
  const canvas = $('screen'), pad = $('pad'), overlay = $('overlay');
  const message = $('message'), detail = $('detail'), go = $('go');
  const bar = $('bar'), statsBox = $('stats');

  const token = new URLSearchParams(location.hash.slice(1)).get('k') || '';
  const clock = CouchviewClock.createClock();
  const view = CouchviewView.createView();
  let ws = null;
  let player = null;
  let screenSize = { w: 0, h: 0 };
  let mode = 'direct';
  let retry = 0, retryTimer = 0;
  let wanted = false;                 // the user asked to be connected
  let wakeLock = null;

  // ---- messages to the Mac ---------------------------------------------------

  function send(msg) {
    if (ws && ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(msg));
  }

  // Continuous input is coalesced to one message per animation frame, so a busy
  // finger can't flood the socket (couchpad's lesson, note 303 there).
  const pending = { move: null, scroll: null, scrollAt: null, drag: null };
  function flush() {
    if (pending.move) { send({ t: 'move', dx: round(pending.move.dx), dy: round(pending.move.dy) }); pending.move = null; }
    if (pending.scroll) { send({ t: 'scroll', dx: round(pending.scroll.dx), dy: round(pending.scroll.dy) }); pending.scroll = null; }
    if (pending.scrollAt) { const s = pending.scrollAt; send({ t: 'scroll-at', x: s.x, y: s.y, dx: round(s.dx), dy: round(s.dy) }); pending.scrollAt = null; }
    if (pending.drag) { send({ t: 'drag', x: pending.drag.x, y: pending.drag.y }); pending.drag = null; }
  }
  function round(v) { return Math.round(v * 10) / 10; }
  function sendNow(msg) { flush(); send(msg); }

  // ---- layout ---------------------------------------------------------------

  function layout() {
    view.resize(innerWidth, innerHeight, canvas.width, canvas.height);
    const { k, ox, oy } = view.transform;
    canvas.style.width = canvas.width + 'px';
    canvas.style.height = canvas.height + 'px';
    canvas.style.transform = `translate(${ox}px, ${oy}px) scale(${k})`;
  }
  addEventListener('resize', layout);
  new ResizeObserver(layout).observe(document.documentElement);

  // ---- touch ----------------------------------------------------------------

  // Mac points per screen px, so a scroll moves the content as far as the finger did.
  function scrollGain() {
    const macPoints = screenSize.w ? screenSize.w / (devicePixelRatioOfMac()) : canvas.width;
    return macPoints / (canvas.width * view.scale);
  }
  function devicePixelRatioOfMac() { return canvas.width >= 2000 ? 2 : 1; }

  const direct = CouchviewTouch.createDirect({
    send: sendNow,
    scrollAt(x, y, dx, dy) {
      const g = scrollGain();
      const p = pending.scrollAt || { x, y, dx: 0, dy: 0 };
      p.dx += dx * g; p.dy += dy * g;
      pending.scrollAt = p;
    },
    drag(x, y) { pending.drag = { x, y }; },
    pinch(kind, a, b) {
      if (kind === 'start') view.pinchStart(a, b);
      else if (kind === 'move') { view.pinchMove(a, b); layout(); }
      else view.pinchEnd();
    },
    hint(kind, x, y) { showHint(x, y); },
  }, (x, y) => view.toPicture(x, y));

  const settings = { speed: 1.4, invert: false };
  // gestures.js keeps couchpad's global name, so the copy stays byte-for-byte the original.
  const trackpad = CouchpadGestures.createRecogniser({
    move(dx, dy) { const p = pending.move || { dx: 0, dy: 0 }; p.dx += dx; p.dy += dy; pending.move = p; },
    scroll(dx, dy) { const p = pending.scroll || { dx: 0, dy: 0 }; p.dx += dx; p.dy += dy; pending.scroll = p; },
    send: sendNow,
  }, settings);

  function recogniser() { return mode === 'direct' ? direct : trackpad; }

  pad.addEventListener('pointerdown', (e) => {
    e.preventDefault();
    pad.setPointerCapture(e.pointerId);
    hideBarSoon();
    recogniser().down(e.pointerId, e.clientX, e.clientY, e.timeStamp);
  });
  pad.addEventListener('pointermove', (e) => {
    const events = e.getCoalescedEvents ? e.getCoalescedEvents() : [e];
    for (const c of (events.length ? events : [e])) recogniser().move(e.pointerId, c.clientX, c.clientY, c.timeStamp);
  });
  pad.addEventListener('pointerup', (e) => { recogniser().up(e.pointerId, e.timeStamp); hideHint(); });
  pad.addEventListener('pointercancel', (e) => { recogniser().cancel(e.pointerId, e.timeStamp); hideHint(); });
  // iOS still fires gesture events for pinches on the page; stop Safari zooming it.
  for (const t of ['gesturestart', 'gesturechange', 'gestureend']) document.addEventListener(t, (e) => e.preventDefault());

  function frameLoop(t) {
    if (mode === 'direct' && direct.active) direct.tick(performance.now());
    flush();
    requestAnimationFrame(frameLoop);
  }
  requestAnimationFrame(frameLoop);

  const hint = $('hint');
  function showHint(x, y) { hint.style.left = x + 'px'; hint.style.top = y + 'px'; hint.classList.add('on'); }
  function hideHint() { hint.classList.remove('on'); }

  // ---- the bar --------------------------------------------------------------

  let barTimer = 0;
  function hideBarSoon() {
    clearTimeout(barTimer);
    if (!bar.hidden) barTimer = setTimeout(() => { bar.hidden = true; }, 4000);
  }
  $('more').addEventListener('click', () => { bar.hidden = !bar.hidden; hideBarSoon(); });
  bar.addEventListener('click', (e) => {
    const b = e.target.closest('button');
    if (!b) return;
    hideBarSoon();
    if (b.dataset.key) sendNow({ t: 'key', k: b.dataset.key });
    else if (b.dataset.media) sendNow({ t: 'media', k: b.dataset.media });
  });
  $('mode').addEventListener('click', () => {
    mode = mode === 'direct' ? 'trackpad' : 'direct';
    $('mode').textContent = mode === 'direct' ? 'Direct' : 'Trackpad';
    try { localStorage.setItem('couchview.mode', mode); } catch (_) {}
  });
  try {
    if (localStorage.getItem('couchview.mode') === 'trackpad') { mode = 'trackpad'; $('mode').textContent = 'Trackpad'; }
  } catch (_) {}
  $('fit').addEventListener('click', () => { view.fit(); layout(); });
  $('statsToggle').addEventListener('click', () => { statsBox.hidden = !statsBox.hidden; });

  // ---- overlay --------------------------------------------------------------

  function show(text, more, button) {
    message.textContent = text;
    detail.textContent = more || '';
    go.textContent = button || 'Connect';
    go.hidden = button === null;
    overlay.classList.add('show');
  }
  function hide() { overlay.classList.remove('show'); }

  function preflight() {
    if (!token) {
      return ['No pairing code in this link.', 'Scan the QR code in the couchview menu on your Mac again.'];
    }
    if (!window.isSecureContext) {
      return ['This page isn’t running securely.', 'Open the https:// link from the QR code.'];
    }
    if (!('VideoDecoder' in window)) {
      return ['Video can’t start yet.',
        'If you haven’t yet: install the couchview certificate (menu → Send certificate via AirDrop),\n' +
        'then Settings → General → About → Certificate Trust Settings → turn on “couchview local CA”.\n' +
        'couchview needs iOS 16.4 or later.'];
    }
    return null;
  }

  go.addEventListener('click', () => {
    const problem = preflight();
    if (problem) { show(problem[0], problem[1], 'Try again'); return; }
    wanted = true;
    // iOS: sound may only start inside a tap, and the silent switch would mute Web
    // Audio unless the session says this is playback (notes/402-...).
    try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch (_) {}
    ensurePlayer().unlockAudio();
    keepAwake();
    connect();
  });

  // ---- connection -----------------------------------------------------------

  function ensurePlayer() {
    if (!player) player = CouchviewPlayer.createPlayer(canvas, clock, () => send({ t: 'key-frame' }));
    return player;
  }

  function connect() {
    clearTimeout(retryTimer);
    if (ws) { try { ws.close(); } catch (_) {} }
    show('Connecting…', location.host, null);
    const scheme = location.protocol === 'https:' ? 'wss:' : 'ws:';
    const sock = new WebSocket(`${scheme}//${location.host}/ws`);
    sock.binaryType = 'arraybuffer';
    ws = sock;
    let byeReason = null;

    sock.onopen = () => { sock.send(JSON.stringify({ t: 'hello', token })); };
    sock.onmessage = (e) => {
      const arrival = performance.now();
      if (typeof e.data === 'string') {
        let m;
        try { m = JSON.parse(e.data); } catch (_) { return; }
        if (m.t === 'welcome') {
          retry = 0;
          screenSize = { w: m.w, h: m.h };
          document.title = `couchview · ${m.name}`;
          ensurePlayer().start();
          hide();
        } else if (m.t === 'bye') {
          byeReason = m.reason;
        }
        return;
      }
      const msg = CouchviewWire.parse(e.data);
      if (!msg) return;
      if (msg.kind === 'config') { player.handle(msg, arrival); layout(); }
      else player.handle(msg, arrival);
    };
    sock.onclose = () => {
      if (ws !== sock) return;
      ws = null;
      if (player) player.stop();
      // Only a silent drop reconnects on its own; a Mac that said why stays put,
      // so two phones never fight over the stream (couchpad note 403).
      const reasons = {
        replaced: ['Another device is watching now.', 'Tap to take the stream back.'],
        'new-code': ['The pairing code changed.', 'Scan the new QR code on the Mac.'],
        'bad-token': ['This link’s pairing code is no longer valid.', 'Scan the QR code on the Mac again.'],
        stopped: ['couchview was stopped on the Mac.', 'Press Start on the Mac, then tap Reconnect.'],
      };
      if (byeReason && reasons[byeReason]) {
        wanted = false;
        const [a, b] = reasons[byeReason];
        show(a, b, byeReason === 'new-code' || byeReason === 'bad-token' ? null : 'Reconnect');
        return;
      }
      if (!wanted) return;
      const wait = [500, 1000, 2000, 5000][Math.min(retry++, 3)];
      show('Connection lost — retrying…',
        retry > 3 ? 'Is couchview running on the Mac, and are both on the same Wi-Fi?\n' +
          'If this never connected: the certificate may not be trusted yet.' : '', 'Retry now');
      retryTimer = setTimeout(connect, wait);
    };
  }

  // A locked phone kills the socket; reconnect when it's back.
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) {
      if (player) player.suspendAudio();
    } else if (wanted) {
      keepAwake();
      if (player) player.unlockAudio();
      if (!ws) connect();
    }
  });

  // Watching a film means not touching the phone; without this it locks in 30 s.
  async function keepAwake() {
    try {
      if ('wakeLock' in navigator && (!wakeLock || wakeLock.released)) {
        wakeLock = await navigator.wakeLock.request('screen');
      }
    } catch (_) { /* not allowed right now; tried again on next visibility change */ }
  }

  // ---- stats ----------------------------------------------------------------

  let last = { shown: 0, bytes: 0, t: performance.now() };
  setInterval(() => {
    if (statsBox.hidden || !player) return;
    const s = player.stats, t = performance.now(), dt = (t - last.t) / 1000;
    statsBox.textContent =
      `${s.width}×${s.height}  ${((s.shown - last.shown) / dt).toFixed(0)} fps  ` +
      `${((s.bytes - last.bytes) * 8 / dt / 1e6).toFixed(1)} Mbps\n` +
      `delay ${clock.delay} ms  late ${clock.lates}  dropped ${s.dropped}  audio late ${s.audioLate}\n` +
      `audio ${player.audioState}  mode ${mode}  zoom ${view.zoom.toFixed(1)}×`;
    last = { shown: s.shown, bytes: s.bytes, t };
  }, 1000);

  // Read-only window for the automated browser test (Tests/e2e); harmless otherwise.
  window.couchviewDebug = {
    get stats() { return player ? Object.assign({}, player.stats, { delay: clock.delay, audio: player.audioState }) : null; },
    get view() { return view.transform; },
    get connected() { return !!ws && ws.readyState === WebSocket.OPEN; },
    get overlay() { return overlay.classList.contains('show') ? message.textContent : null; },
  };

  layout();
  const problem = preflight();
  if (problem) show(problem[0], problem[1], 'Try again');
  else show('Tap to connect', 'Sound starts with this tap.', 'Connect');
})();
