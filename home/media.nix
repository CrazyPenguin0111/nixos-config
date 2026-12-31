{
  config,
  pkgs,
  lib,
  ...
}:
let
  home = config.home.homeDirectory;
  bridge = "${home}/.local/lib/homepod-airplay2/bridge.py";
in
{
  # Steam's existing desktop entry calls this path. The NixOS Steam module
  # provides libextest, so no previous distro's LD_PRELOAD is needed.
  home.file.".local/bin/steam-desktop-control".source =
    pkgs.writeShellScript "steam-desktop-control" ''exec /run/current-system/sw/bin/steam "$@"'';
  xdg.configFile = {
    "autostart/OpenRGB.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=OpenRGB
      Exec=${pkgs.openrgb}/bin/openrgb --startminimized
      Icon=OpenRGB
      Terminal=false
    '';
    "pipewire/pipewire-pulse.conf.d/70-homepod-airplay2.conf".source =
      ../dotfiles/media/70-homepod-airplay2.conf;
  };
  systemd.user.services.homepod-airplay2 = {
    Unit = {
      Description = "HomePod stereo desktop bridge";
      Wants = [ "pipewire-pulse.service" ];
      After = [ "pipewire-pulse.service" ];
      ConditionPathExists = [
        bridge
        "${home}/.config/homepod-airplay2/config.json"
      ];
      StartLimitIntervalSec = 0;
    };
    Service = {
      ExecStart = "${pkgs.python3}/bin/python3 ${bridge}";
      Environment = [
        "NIX_LD=/run/current-system/sw/share/nix-ld/lib/ld.so"
        "NIX_LD_LIBRARY_PATH=/run/current-system/sw/share/nix-ld/lib"
      ];
      Restart = "on-failure";
      RestartSec = 5;
      RuntimeDirectory = "homepod-airplay2";
      RuntimeDirectoryMode = "0700";
      NoNewPrivileges = true;
      UMask = "0077";
      KillMode = "mixed";
      TimeoutStopSec = 15;
    };
    Install.WantedBy = [ "default.target" ];
  };
}
