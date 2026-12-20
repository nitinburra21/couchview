// Reads the Mac's binary media messages. Layout: notes/112-wire-protocol.md.
// Pure — no DOM — so Node tests it against the same golden bytes as the Swift side.
(function (root) {
  'use strict';

  const KIND = { config: 1, video: 2, audio: 3 };

  // pts travels as i64 microseconds; a Number holds integers exactly up to 2^53,
  // which is 285 years of microseconds.
  function i64(view, at) {
    return Number(view.getBigInt64(at, true));
  }

  /** ArrayBuffer → a message object, or null if it isn't one we understand. */
  function parse(buf) {
    if (!(buf instanceof ArrayBuffer) || buf.byteLength < 1) return null;
    const view = new DataView(buf);
    const bytes = new Uint8Array(buf);
    switch (bytes[0]) {
      case KIND.config: {
        if (buf.byteLength < 6) return null;
        const width = view.getUint16(1, true);
        const height = view.getUint16(3, true);
        const n = bytes[5];
        if (buf.byteLength < 6 + n + 7) return null;
        let codec = '';
        for (let i = 0; i < n; i++) codec += String.fromCharCode(bytes[6 + i]);
        if (!/^avc1\.[0-9a-f]{6}$/.test(codec)) return null;
        return { kind: 'config', width, height, codec, description: bytes.slice(6 + n) };
      }
      case KIND.video: {
        if (buf.byteLength < 11) return null;
        return {
          kind: 'video',
          key: (bytes[1] & 1) === 1,
          pts: i64(view, 2),
          data: bytes.subarray(10),
        };
      }
      case KIND.audio: {
        if (buf.byteLength < 16) return null;
        const channels = bytes[1];
        const rate = view.getUint32(4, true);
        const pts = i64(view, 8);
        const samples = (buf.byteLength - 16) >> 1;
        if (channels < 1 || channels > 8 || rate < 8000 || rate > 192000 || samples % channels) return null;
        const pcm = new Int16Array(samples);
        for (let i = 0; i < samples; i++) pcm[i] = view.getInt16(16 + i * 2, true);
        return { kind: 'audio', channels, rate, pts, pcm, frames: samples / channels };
      }
      default:
        return null;
    }
  }

  const api = { parse, KIND };
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.CouchviewWire = api;
})(typeof window !== 'undefined' ? window : globalThis);
