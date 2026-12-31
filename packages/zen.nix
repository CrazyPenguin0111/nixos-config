{ pkgs, zen-browser }:
let
  zen = zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.beta-unwrapped;
  wrapZen = import "${zen-browser}/wrap-zen.nix" pkgs.wrapFirefox;
  # Gecko looks for AutoConfig beside the real executable, behind the Nix wrapper.
  themed = zen.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      app="$out/lib/zen-bin-${zen.version}"
      install -m644 ${./zen-noctalia.js} "$app/noctalia.cfg"
      chmod u+w "$app/defaults/pref"
      # Allow this immutable AutoConfig script to use Gecko's stylesheet service.
      cat > "$app/defaults/pref/noctalia.js" <<'EOF'
      pref("general.config.filename", "noctalia.cfg");
      pref("general.config.obscure_value", 0);
      pref("general.config.sandbox_enabled", false);
      EOF
    '';
  });
in
wrapZen themed { icon = "zen-browser"; }
