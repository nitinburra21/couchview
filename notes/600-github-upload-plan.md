---
id: 600
title: GitHub upload plan
summary: The exact commands, in order, to put couchview on GitHub from nothing — git identity, init, a check that no key file is staged, the first commit, gh repo create, push — with what each does and what to expect.
tags: [shipping, github]
gate: 6
status: approved
created: 2026-09-25
---

# GitHub upload plan

**Not run.** Publishing is Nitin's call. Everything below assumes no repo exists yet.
Run it from `~/personal projects/couchview`.

**0. One-time git identity.** This Mac has none set yet (checked 2026-09-25).
```sh
git config --global user.name  "Nitin Burra"
git config --global user.email "<the address GitHub knows you by>"
```

**1. Make the repo.** `-b main` names the first branch `main`.
```sh
git init -b main
```
*Expect:* `Initialized empty Git repository in …/couchview/.git/`

**2. Stage everything, then check no secret came with it.** `.gitignore` already
excludes `.build/`, `build/`, `*.pem` and `*.cer`. couchview's real keys live in
`~/Library/Application Support/couchview`, outside the repo, but check anyway.
```sh
git add .
git status --short | grep -Ei '\.(pem|p12|cer|keychain)|token' || echo "clean: no key files staged"
```
*Expect:* `clean: no key files staged`. Anything else: `git rm --cached <file>` and add it to `.gitignore`.

**3. The first commit.**
```sh
git commit -F - <<'MSG'
couchview v0.1.0: the Mac screen on an iPhone, at movie quality

Streams the main display and system sound to an iPhone web page over the
home Wi-Fi, and turns touches on the picture into clicks on the Mac.

- Mac: Swift menu-bar app. ScreenCaptureKit → VideoToolbox H.264 (no
  B-frames, keyframes on demand) → Hummingbird over TLS; CGEvent for input.
- iPhone: plain HTML/JS. WebCodecs hardware decode, Web Audio, one
  playout clock for lip sync; direct-touch and couchpad trackpad modes.
- Security: local CA name-constrained to .local and private IPs, 128-bit
  pairing token, one viewer, release-all on disconnect.
- 476 automated tests incl. a real-browser end-to-end run; four real bugs
  found and fixed (notes/501–504).

Design, decisions and build log: notes/ (Obsidian vault, start at 000-graph).
MSG
```
*Expect:* `[main (root-commit) abc1234] couchview v0.1.0: …` and about 90 files.

**4. Create the GitHub repo and push, in one step.** `gh` is installed (2.100).
Log in first if needed: `gh auth login`.
```sh
gh repo create couchview --public --source . --push \
  --description "Your Mac's screen and sound on your iPhone at movie quality — tap to click. Swift + WebCodecs."
```
*Expect:* a URL like `https://github.com/<you>/couchview`, and
`branch 'main' set up to track 'origin/main'`. Use `--private` instead of `--public` if you prefer.

**5. Check it.**
```sh
gh repo view --web
```
*Expect:* the README renders. The `notes/` folder browses as Markdown, and
wikilinks show as plain text on GitHub. They are for Obsidian.

**Later, every change:** `git add -A && git commit -m "…" && git push`.

**Up:** [[000-graph]]

**Links:** [[601-couchview-as-a-mac-app]] · [[500-test-strategy]] · [[115-threat-model]] · [[001-charter]]
