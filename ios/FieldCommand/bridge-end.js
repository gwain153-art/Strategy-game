/* Field Command native bridge, part 2. Runs after the game has booted.
   Hooks haptics onto the game's existing sound calls, buzzes on win/loss,
   clears saves left by older builds, and gives the app a pause-and-save hook
   for when you leave. */
(function () {
  var hap = window.FCNative.haptic;
  var lastHap = 0;
  var MAP = {
    select: "selection", order: "light", build: "light", done: "medium",
    tech: "success", alert: "warning", nope: "error"
  };

  if (typeof sfx === "function") {
    var origSfx = sfx;
    sfx = function (kind) {
      var h = MAP[kind];
      if (h) {
        var now = performance.now();
        if (now - lastHap > 70) { lastHap = now; hap(h); }
      }
      return origSfx.apply(this, arguments);
    };
  }

  if (typeof endGame === "function") {
    var origEnd = endGame;
    endGame = function (r) {
      hap(r === "win" ? "win" : "lose");
      return origEnd.apply(this, arguments);
    };
  }

  /* the game only tidies localStorage, so tidy the native store too */
  try {
    window.storage.list("fieldcommand_save_").then(function (r) {
      r.keys.forEach(function (k) { if (k !== SAVE_KEY) window.storage.delete(k); });
    });
  } catch (e) {}

  window.FCNative.pauseAndSave = function () {
    try {
      if (S && !S.over && !S.paused) setPaused(true);
      if (S && !S.over) saveGame();
    } catch (e) {}
  };
})();
