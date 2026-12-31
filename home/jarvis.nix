{
  pkgs,
  config,
  lib,
  ...
}:
let
  home = config.home.homeDirectory;
  plugin = "${home}/.local/share/noctalia/plugins/jarvis";
  prefix = "${home}/anaconda3/envs/jarvis";
  python = "${prefix}/bin/python";
  # The relocated Anaconda base has an old absolute path in bin/conda.
  conda = pkgs.writeShellScriptBin "conda" ''
    exec "$HOME/anaconda3/bin/python" -B -I -m conda "$@"
  '';
  setup = pkgs.writeShellScriptBin "jarvis-setup" ''
    set -eu
    prefix=${lib.escapeShellArg prefix}
    if [[ ! -f "$prefix/conda-meta/history" ]]; then
      if [[ -e "$prefix" || -L "$prefix" ]]; then
        echo "Unexpected directory at $prefix. Please review it before retrying." >&2
        exit 1
      fi
      ${conda}/bin/conda create --yes --no-default-packages --prefix "$prefix" \
        --file ${../dotfiles/jarvis/conda-linux-64.lock}
    fi
    "$prefix/bin/python" -I -c 'import sys; assert sys.version_info[:2] == (3, 12)'
    ${pkgs.uv}/bin/uv pip install --python "$prefix/bin/python" --link-mode copy \
      --no-deps -r ${../dotfiles/jarvis/requirements.txt}
    "$prefix/bin/python" -I -m pip check
  '';
  runtime = pkgs.writeShellScript "jarvis-runtime" ''
    set -eu
    unset PYTHONHOME PYTHONPATH VIRTUAL_ENV
    export PYTHONNOUSERSITE=1
    export CONDA_DEFAULT_ENV=jarvis CONDA_PREFIX=${lib.escapeShellArg prefix}
    export PATH="$CONDA_PREFIX/bin:$HOME/.local/bin:/run/wrappers/bin:/etc/profiles/per-user/$USER/bin:/run/current-system/sw/bin:$PATH"
    export NIX_LD=/run/current-system/sw/share/nix-ld/lib/ld.so
    export NIX_LD_LIBRARY_PATH=/run/current-system/sw/share/nix-ld/lib
    export PHONEMIZER_ESPEAK_LIBRARY=${lib.getLib pkgs.espeak-ng}/lib/libespeak-ng.so.1
    export PYTHONUNBUFFERED=1
    if [[ "$1" == cli ]]; then
      shift
      exec ${pkgs.runtimeShell} ${../dotfiles/jarvis/jarvis} "$@"
    fi
    if [[ "$1" == check ]]; then
      exec ${python} -B ${../dotfiles/jarvis/check.py}
    fi
    exec ${python} ${plugin}/backend.py serve
  '';
in
{
  # Models, code, voices, accounts, tokens and chat history stay on /home.
  # Never put the contents of an assistant's private data directory in the store.
  home.file.".local/bin/jarvis" = {
    source = pkgs.writeShellScript "jarvis" ''exec ${runtime} cli "$@"'';
    executable = true;
  };
  home.packages = [
    conda
    setup
    (pkgs.writeShellScriptBin "jarvis-check" "exec ${runtime} check")
  ];
  xdg.dataFile = {
    "applications/noctalia-jarvis.desktop".source = ../dotfiles/jarvis/noctalia-jarvis.desktop;
    "applications/jarvis-beeper.desktop".source = ../dotfiles/jarvis/jarvis-beeper.desktop;
  };
  systemd.user.services.noctalia-jarvis = {
    Unit = {
      Description = "J.A.R.V.I.S voice assistant for Noctalia";
      PartOf = [ "graphical-session.target" ];
      After = [
        "graphical-session.target"
        "pipewire.service"
      ];
      ConditionPathExists = [
        "${plugin}/backend.py"
        "${plugin}/plugin.toml"
        "${prefix}/conda-meta/history"
        python
      ];
    };
    Service = {
      ExecStart = "${runtime} serve";
      WorkingDirectory = plugin;
      Restart = "on-failure";
      RestartSec = 3;
      TimeoutStopSec = 8;
      KillMode = "control-group";
      UMask = "0077";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
