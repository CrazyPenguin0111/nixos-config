# Electron Forge can exit successfully with a partially unpacked Electron
# archive and no application. Use a synchronous extractor on the local zip
# generated from nixpkgs' pinned Electron distribution.
{ ytmdesktop, unzip }:
ytmdesktop.overrideAttrs (old: {
  preBuild = (old.preBuild or "") + ''
    substituteInPlace node_modules/@electron/packager/dist/unzip.js \
      --replace-fail 'await (0, extract_zip_1.default)(zipPath, { dir: targetDir });' \
        'require("node:child_process").execFileSync("${unzip}/bin/unzip", ["-qq", zipPath, "-d", targetDir]);'
  '';
  postBuild = (old.postBuild or "") + ''
    test -s out/*/resources/app.asar
  '';
})
