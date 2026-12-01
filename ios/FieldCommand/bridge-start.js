/* Field Command native bridge, part 1. Runs before the game's own script.
   Gives the game a window.storage that the app writes to disk, so saves survive
   iOS clearing web data. The game already prefers window.storage over
   localStorage, so index.html needs no changes. __SEED__ is replaced by the app
   with whatever was saved last time. */
(function () {
  var seed = __SEED__;
  var mem = new Map(Object.keys(seed).map(function (k) { return [k, String(seed[k])]; }));
  function post(m) {
    try { window.webkit.messageHandlers.fc.postMessage(m); } catch (e) {}
  }
  window.storage = {
    get: async function (k) { return mem.has(k) ? { key: k, value: mem.get(k) } : null; },
    set: async function (k, v) {
      v = String(v); mem.set(k, v); post({ t: "set", k: k, v: v });
      return { key: k, value: v };
    },
    delete: async function (k) {
      mem.delete(k); post({ t: "del", k: k });
      return { key: k, deleted: true };
    },
    list: async function (p) {
      return { keys: Array.from(mem.keys()).filter(function (k) { return !p || k.indexOf(p) === 0; }) };
    }
  };
  window.FCNative = {
    native: true,
    haptic: function (kind) { post({ t: "hap", k: kind }); }
  };
})();
