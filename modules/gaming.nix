{ config, pkgs, ... }:
let
  # CachyOS gaming-meta shader cache limits. Steam needs these right away,
  # including when launched from a desktop that predates the system switch.
  shaderCache = {
    __GL_SHADER_DISK_CACHE_SIZE = "12000000000";
    MESA_SHADER_CACHE_MAX_SIZE = "12G";
  };
  # Existing game shortcuts use the CachyOS "game-performance %command%" syntax.
  # Power profiles are held per process, so overlapping games work correctly.
  gamePerformance = pkgs.writeShellScriptBin "game-performance" ''
    set -eu
    if (( $# == 0 )); then
      echo "Usage: game-performance COMMAND [ARG ...]" >&2
      exit 2
    fi
    ppd=${pkgs.power-profiles-daemon}/bin/powerprofilesctl
    if ! "$ppd" list | ${pkgs.gnugrep}/bin/grep -q 'performance:'; then
      exec "$@"
    fi
    if [[ -n "''${GAME_PERFORMANCE_SCREENSAVER_ON:-}" ]]; then
      exec "$ppd" launch -p performance -r "Gaming" -- "$@"
    fi
    exec ${pkgs.systemd}/bin/systemd-inhibit --what=idle:sleep \
      --who=game-performance --why="Game running" \
      "$ppd" launch -p performance -r "Gaming" -- "$@"
  '';
in
{
  # Whiteout already uses a 1000 Hz dynamic-preemption kernel and NVMe "none".
  # On this AC-powered desktop, keep the HD audio codec awake between sounds.
  boot.kernelParams = [
    "preempt=full"
    "snd_hda_intel.power_save=0"
  ];
  boot.kernelModules = [ "ntsync" ];

  # CachyOS-Settings 1.5.0, 70-cachyos-settings.conf and 30-zram.rules.
  # Zstd zram is the only swap device on this workstation.
  boot.kernel.sysctl = {
    "vm.swappiness" = if config.zramSwap.enable then 150 else 100;
    "vm.page-cluster" = 0;
    "vm.vfs_cache_pressure" = 50;
    "vm.dirty_background_ratio" = 3;
    "vm.dirty_ratio" = 10;
    "net.core.netdev_max_backlog" = 4096;
  };
  systemd.tmpfiles.rules = [
    "w /sys/kernel/mm/transparent_hugepage/defrag - - - - madvise"
  ];
  # Keep the legacy soft limit for select(2) clients. Wine can raise its own limit.
  systemd.settings.Manager.DefaultLimitNOFILE = "1024:2097152";
  systemd.user.settings.Manager.DefaultLimitNOFILE = "1024:1048576";

  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };

  environment.sessionVariables = shaderCache;
  environment.systemPackages = [ gamePerformance ];
  programs = {
    steam = {
      enable = true;
      extest.enable = true;
      package = pkgs.steam.override { extraEnv = shaderCache; };
      extraCompatPackages = [
        pkgs.proton-cachyos-bin
        pkgs.proton-ge-bin
      ];
      protontricks.enable = true;
      extraPackages = [
        gamePerformance
        pkgs.gamescope
        pkgs.mangohud
      ];
    };
    gamescope = {
      enable = true;
      enableWsi = true;
    };
    # Keep gamemoderun for existing shortcuts. Ananicy owns process priority.
    gamemode = {
      enable = true;
      settings.general.renice = 0;
    };
  };
}
