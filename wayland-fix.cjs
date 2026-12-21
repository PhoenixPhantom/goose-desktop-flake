const path = require("path");
const { pathToFileURL } = require("url");
const { app } = require("electron");
const pkg = require("./package.json");

app.on("browser-window-created", (_event, win) => {
  win.webContents.once("did-finish-load", () => {
    setTimeout(() => {
      if (win.isDestroyed() || win.isVisible()) return;
      if (win.listenerCount("ready-to-show") > 0) {
        console.error("[wayland-fix] ready-to-show stalled; emitting manually");
        win.emit("ready-to-show");
      } else {
        console.error("[wayland-fix] window still hidden after load; calling show()");
        win.show();
      }
    }, 250);
  });
});

const entry = path.resolve(__dirname, pkg._origMain);
if (pkg.type === "module" || entry.endsWith(".mjs")) {
  import(pathToFileURL(entry).href);
} else {
  require(entry);
}
