{
  lib,
  spotify,
  spicetify-cli,
  symlinkJoin,
  runCommand,
  writeShellScript,
  coreutils,
  util-linux,
}:
let
  stock = "${spotify}/share/spotify";
  # Spotify locates Apps beside its executable. Keep the original Nix wrapper,
  # libraries and resources, with a private executable and writable UI files.
  wrapper = runCommand "spotify-launcher" { } ''
    substitute ${stock}/spotify "$out" \
      --replace-fail '${stock}/.spotify-wrapped' '$(dirname "$0")/.spotify-wrapped'
    chmod +x "$out"
  '';
  prepare = writeShellScript "prepare-spicetify" ''
    set -euo pipefail
    umask 077
    export PATH=${lib.makeBinPath [ coreutils util-linux spicetify-cli ]}:$PATH
    dir=$1
    config=''${XDG_CONFIG_HOME:-$HOME/.config}
    prefs="$config/spotify/prefs"
    mkdir -p "$dir" "$config/spotify"
    exec 9>"$dir/.lock"
    flock 9
    if [[ -f "$dir/Apps/xpui/user.css" && -f "$dir/.source" && $(<"$dir/.source") == "$0" ]]; then
      exit 0
    fi

    rm -f "$dir/.source"
    for file in ${stock}/*; do
      case ''${file##*/} in
        Apps|spotify) continue ;;
      esac
      ln -sfn "$file" "$dir/"
    done
    cp --remove-destination ${stock}/.spotify-wrapped "$dir/"
    ln -sfn ${wrapper} "$dir/spotify"
    rm -rf -- "$dir/Apps"
    cp -r ${stock}/Apps "$dir/"
    chmod -R u+w "$dir/Apps"
    if [[ ! -f "$prefs" ]]; then touch "$prefs"; fi
    spicetify config spotify_path "$dir" prefs_path "$prefs" check_spicetify_update 0
    spicetify --no-restart backup apply
    test -f "$dir/Apps/xpui/user.css"
    echo "$0" > "$dir/.source"
  '';
  launcher = writeShellScript "spotify" ''
    dir="''${XDG_DATA_HOME:-$HOME/.local/share}/whiteout/spotify"
    if ${prepare} "$dir"; then
      exec "$dir/spotify" "$@"
    fi
    echo "Spicetify setup failed, starting stock Spotify" >&2
    exec ${spotify}/bin/spotify "$@"
  '';
in
symlinkJoin {
  name = "spotify-spicetify-${spotify.version}";
  paths = [ spotify ];
  postBuild = ''
    ln -sfn ${launcher} "$out/bin/spotify"
  '';
}
