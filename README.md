# couchview

**Your Mac's screen and sound on your iPhone, good enough for a film — and tap the
picture to click.** Over your own Wi-Fi, encrypted, with nothing to install on the phone.

- **Movie quality:** native resolution (up to 2560 px wide) at 60 fps, hardware H.264
  on the Mac, hardware decoding on the iPhone via WebCodecs, sound in sync.
- **Low latency:** designed for about 100 ms from the Mac's screen to the phone's glass on 5 GHz Wi-Fi (the stats overlay shows the live playout delay).
- **Touch:** tap where you see to click there, hold for a right-click, hold-and-drag to
  drag, swipe to scroll, pinch to zoom the picture. Or switch to a trackpad mode.
- **Movie keys:** play/pause, space, ← →, esc, F, volume.
- **No app on the phone:** it's a web page the Mac serves. Add it to the Home Screen and
  it opens full screen.
- **Private:** TLS on every byte, a secret pairing code, one viewer at a time. The
  certificate authority couchview makes can only vouch for `.local` names — never for a
  real website.

## Requirements

- A Mac with macOS 14 or later (Apple silicon recommended — hardware encoding).
- An iPhone with iOS 16.4 or later, on the same Wi-Fi.
- Apple's Command Line Tools (`xcode-select --install`). Xcode itself is **not** needed.

## Install

```sh
git clone https://github.com/<you>/couchview.git
cd couchview
scripts/make-signing-identity.sh     # once — keeps macOS permissions across rebuilds
scripts/build.sh --install           # → /Applications/couchview.app
```

## First run (about two minutes, once)

1. Open **couchview** — a TV icon appears in the menu bar. Click it, press **Start**.
2. Grant **Screen Recording** and **Accessibility** when asked (the panel shows ✓ for each).
3. Click **Send certificate via AirDrop…** and send it to your iPhone. On the iPhone:
   **Settings → Profile Downloaded → Install**, then
   **Settings → General → About → Certificate Trust Settings → turn on "couchview local CA"**.
   Why this is needed: browsers only allow hardware video decoding on HTTPS pages.
4. Scan the QR code in the panel with the iPhone camera. Tap **Connect**.
5. Optional: **Share → Add to Home Screen** for a full-screen app.

## Use

| On the picture | Does |
|---|---|
| tap | click there |
| double-tap | double-click |
| hold, lift | right-click |
| hold, then move | drag |
| swipe | scroll |
| two fingers | zoom / pan the picture (on the phone only) |

Tap **•••** for the key bar, the Direct/Trackpad switch, **Fit** and live stats.

## From anywhere (Tailscale)

Put the Mac and iPhone on the same [Tailscale](https://tailscale.com) account, then:

```
git clone <this repo> && cd couchview
scripts/setup.sh     # builds, checks Tailscale and permissions, lists what is left for you
scripts/remote.sh    # prints https://<mac>.<tailnet>.ts.net/#k=… — open it on the iPhone
```

couchview listens on loopback only; `tailscale serve` fronts it with a real certificate, so nothing is
exposed to the internet and the phone installs no certificate. Once per tailnet, enable MagicDNS and
HTTPS Certificates in the Tailscale admin console. Using Claude Code? Give it the repo link: `CLAUDE.md`
tells it how to set the Mac up.

## Command line

```sh
.build/debug/couchview --headless              # no UI; prints the URL and a QR code
.build/debug/couchview --headless --test-pattern   # synthetic picture + beep; no permissions
.build/debug/couchview --bitrate 35            # 2–80 Mbps (default 20)
```

`--port N` (default 47900), `--dev-http` (plain HTTP on 127.0.0.1, for desktop-browser
testing). Exit codes: 0 stopped, 1 runtime failure, 2 usage error or port in use.

## Tests

```sh
scripts/test.sh
```

476 cases: Swift core, page JavaScript, attacks on the real server (auth, hostile input,
a stalled phone, TLS), and a real headless Chromium decoding the stream. Needs Node 20+
and Brave or Chrome for the browser layer. See `notes/500-test-strategy.md`.

## How it works

```
ScreenCaptureKit → VideoToolbox H.264 ─┐
     system audio (PCM) ───────────────┼─ wss:// over Wi-Fi ─▶ Safari: WebCodecs → canvas
CGEvent ◀── touches (JSON) ◀───────────┘                        Web Audio → speaker
```

Everything — every decision and why — is in `notes/`, an Obsidian vault. Start at
`notes/000-graph.md`. To learn how the code works from scratch, read
`notes/how the code works/`.

## Limits (v1)

Same Wi-Fi only · one viewer · main display only · no typing (use
[couchpad](../couchpad) alongside) · tested on iPhone Safari only.

## Licence

MIT — see `LICENSE`.
