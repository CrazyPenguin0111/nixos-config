// Zen AutoConfig. Only this Nix store file runs with browser privileges.
(() => {
  if (Services.appinfo.inSafeMode) return;
  Components.utils.importGlobalProperties(["IOUtils", "PathUtils"]);
  const { setTimeout, clearTimeout } = ChromeUtils.importESModule(
    "resource://gre/modules/Timer.sys.mjs"
  );
  const sheets = Cc["@mozilla.org/content/style-sheet-service;1"]
    .getService(Ci.nsIStyleSheetService);
  const cache = Services.env.get("XDG_CACHE_HOME") ||
    PathUtils.join(Services.env.get("HOME"), ".cache");
  const names = [
    "base", "surface", "overlay", "hl_low", "hl_med", "hl_high", "outline",
    "muted", "subtle", "text", "primary", "secondary", "tertiary", "error",
  ];

  // Leave Noctalia's static rules in the profile. Only copy complete hex palettes
  // into the live sheet, never arbitrary CSS or code from the writable cache.
  function palette(css) {
    const blocks = new Map();
    const media = /@media\s*\(prefers-color-scheme:\s*(dark|light)\)\s*\{\s*\*\s*\{([^{}]+)\}\s*\}/g;
    for (const [, mode, body] of css.matchAll(media)) {
      const colors = new Map();
      for (const [, name, hex] of body.matchAll(/--(\w+):\s*(#[\da-f]{6})\s*;/gi)) {
        colors.set(name, hex);
      }
      if (!names.every(name => colors.has(name))) continue;
      const rules = names.map(name => `--${name}: ${colors.get(name)} !important;`).join("\n");
      blocks.set(mode, `@media (prefers-color-scheme: ${mode}) { * { ${rules} } }`);
    }
    return blocks.size === 2 ? [...blocks.values()].join("\n") : null;
  }

  function report(error) {
    // Profiles without the template and missing cache files are both normal.
    if (error.name !== "NotFoundError") Components.utils.reportError(error);
  }

  async function watch(file, scope) {
    const source = PathUtils.join(cache, "noctalia", "zen-browser", "zen-" + file);
    const profile = PathUtils.join(PathUtils.profileDir, "chrome", file);
    const imports = await IOUtils.readUTF8(profile);
    if (!imports.startsWith(`@import "${source}";`)) return;

    let modified, current, timeout, stopped = false;
    Services.obs.addObserver(() => {
      stopped = true;
      clearTimeout(timeout);
    }, "quit-application-granted");

    async function refresh() {
      try {
        const { lastModified } = await IOUtils.stat(source);
        if (modified === lastModified) return;
        const colors = palette(await IOUtils.readUTF8(source));
        if (!colors || stopped) return;
        const css = `@-moz-document ${scope} { ${colors} }`;
        const uri = Services.io.newURI("data:text/css," + encodeURIComponent(css));
        if (!current?.equals(uri)) {
          sheets.loadAndRegisterSheet(uri, sheets.USER_SHEET);
          if (current) sheets.unregisterSheet(current, sheets.USER_SHEET);
          current = uri;
        }
        modified = lastModified;
      } catch (error) {
        if (!stopped) report(error);
      } finally {
        if (!stopped) timeout = setTimeout(refresh, 1000);
      }
    }
    refresh();
  }

  Services.obs.addObserver(function start() {
    Services.obs.removeObserver(start, "browser-delayed-startup-finished");
    if (!Services.prefs.getBoolPref("toolkit.legacyUserProfileCustomizations.stylesheets", false)) return;
    watch("userChrome.css", 'url-prefix("chrome://browser/")').catch(report);
    watch("userContent.css", 'url-prefix("about:"), url-prefix("chrome://mozapps/")').catch(report);
  }, "browser-delayed-startup-finished");
})();
