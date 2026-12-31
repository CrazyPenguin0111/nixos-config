{ pkgs, username, ... }:
let
  # Pinned paths used by the preserved Jarvis plugin, HomePod bridge and
  # existing launchers. Resolve commands from the system, never a user's PATH.
  commands = [
    "avahi-browse"
    "bash"
    "busctl"
    "codex"
    "gio"
    "gpu-screen-recorder"
    "loginctl"
    "mpv"
    "noctalia"
    "notify-send"
    "pactl"
    "parec"
    "pw-record"
    "pw-play"
    "python"
    "python3"
    "slurp"
    "systemctl"
    "systemd-run"
    "timeout"
    "umbriel"
    "wl-copy"
    "xdg-open"
    "xdg-user-dir"
    "zen-browser"
  ];
  migrate = pkgs.writeShellScript "whiteout-prepare-home" ''
    set -eu
    cd "$HOME"
    # Only move broken links from the earlier installations. Keep a backup
    # beside each item and never overwrite one left by a previous migration.
    for path in .nix-profile .nix-defexpr/channels .nix-defexpr/channels_root \
        .cache/.keep .config/git/config .config/environment.d/10-home-manager.conf \
        .local/state/home-manager/gcroots/current-home \
        .local/state/nix/profiles/{profile,home-manager,channels} \
        .config/systemd/user/timers.target.wants/eos-update-notifier.timer \
        .config/systemd/user/default.target.wants/{odysseus-ai,appimagelauncherd,psd}.service \
        .config/systemd/user/pipewire-session-manager.service \
        .config/systemd/user/{default.target,pipewire.service,sockets.target}.wants/{pipewire*,wireplumber*}; do
      if [[ -L "$path" && ! -e "$path" ]]; then
        ${pkgs.coreutils}/bin/mv -nT -- "$path" "$path.before-whiteout"
      fi
    done
    # Home Manager backs up regular files, but declines to replace a foreign
    # enablement link. Move only the two exact links from the old session.
    for path in .config/systemd/user/graphical-session.target.wants/noctalia-jarvis.service \
        .config/systemd/user/default.target.wants/homepod-airplay2.service; do
      expected="$HOME/.config/systemd/user/$(${pkgs.coreutils}/bin/basename "$path")"
      if [[ -L "$path" && "$(${pkgs.coreutils}/bin/readlink "$path")" == "$expected" ]]; then
        ${pkgs.coreutils}/bin/mv -nT -- "$path" "$expected.wants.before-whiteout"
      fi
    done
    # Old local unit masks the NixOS service and its privileged KMS wrapper.
    path=.config/systemd/user/sunshine.service
    if [[ -f "$path" ]] && ${pkgs.gnugrep}/bin/grep -qx 'ExecStart=/usr/bin/sunshine' "$path"; then
      ${pkgs.coreutils}/bin/mv -nT -- "$path" "$path.before-whiteout"
      ${pkgs.coreutils}/bin/mv -nT -- .config/systemd/user/graphical-session.target.wants/sunshine.service \
        "$path.wants.before-whiteout" 2>/dev/null || true
    fi
  '';
in
{
  systemd.tmpfiles.rules =
    map (cmd: "L /usr/bin/${cmd} - - - - /run/current-system/sw/bin/${cmd}") commands
    ++ [ "L /usr/local/bin - - - - /run/current-system/sw/bin" ];
  environment.systemPackages = with pkgs; [
    libnotify
    wl-clipboard
    slurp
    pulseaudio
    glib
    espeak-ng
  ];
  programs.nix-ld.libraries = with pkgs; [
    espeak-ng
    libsndfile
    portaudio
    libffi
    stdenv.cc.cc.lib
  ];
  services.geoclue2.enable = true;
  systemd.services.whiteout-prepare-home = {
    description = "Move obsolete CachyOS and broken Nix profile links aside";
    wantedBy = [ "multi-user.target" ];
    before = [
      "home-manager-${username}.service"
      "display-manager.service"
      "greetd.service"
    ];
    unitConfig.RequiresMountsFor = "/home/${username}";
    serviceConfig = {
      Type = "oneshot";
      User = username;
      ExecStart = migrate;
      RemainAfterExit = true;
    };
  };
}
