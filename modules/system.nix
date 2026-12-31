{
  lib,
  pkgs,
  username,
  inputs,
  ...
}:
let
  zen = inputs.zen-browser.packages.x86_64-linux.beta;
in
{
  system.stateVersion = "26.11";
  nixpkgs.config.allowUnfree = true;
  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
      max-jobs = 4;
      cores = 8;
    };
    registry.nixpkgs.flake = inputs.nixpkgs;
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };
  networking = {
    hostName = "Whiteout";
    networkmanager = {
      enable = true;
      dns = "systemd-resolved";
      plugins = [
        pkgs.networkmanager-openvpn
        pkgs.networkmanager-openconnect
      ];
    };
    firewall = {
      enable = true;
      # Remote administration and streaming only via the authenticated mesh.
      interfaces.tailscale0 = {
        allowedTCPPorts = [
          22
          9090
          47984
          47989
          47990
          48010
        ];
        allowedUDPPorts = [
          47998
          47999
          48000
          48002
          48010
        ];
      };
    };
  };
  time.timeZone = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";
  console.keyMap = "us";
  services.xserver.xkb.layout = "us";

  users = {
    mutableUsers = true;
    groups.${username}.gid = 1000;
    users.${username} = {
      isNormalUser = true;
      uid = 1000;
      group = username;
      description = "Eugene";
      home = "/home/${username}";
      extraGroups = [
        "users"
        "wheel"
        "networkmanager"
        "video"
        "audio"
        "lp"
        "gamemode"
        "i2c"
      ];
      shell = pkgs.zsh;
    };
  };
  home-manager.backupFileExtension = "before-whiteout";
  programs.zsh.enable = true;
  programs.appimage = {
    enable = true;
    binfmt = true;
  };
  programs.dconf.enable = true;
  services = {
    resolved.enable = true;
    timesyncd.enable = true;
    flatpak.enable = true;
    openssh = {
      enable = true;
      openFirewall = false;
      settings = {
        PasswordAuthentication = false;
        PermitRootLogin = "no";
      };
    };
    cockpit = {
      enable = true;
      plugins = [ pkgs.cockpit-files ];
      openFirewall = false;
    };
    tailscale = {
      enable = true;
      openFirewall = false;
    };
    ollama = {
      enable = true;
      user = "ollama";
      modelsDir = "/var/lib/whiteout-models";
      # Whiteout has one RTX 5080. Do not build kernels for nine unused GPU families.
      package = pkgs.ollama-cuda.override { cudaArches = [ "sm_120" ]; };
    };
    gvfs.enable = true;
    udisks2.enable = true;
    upower.enable = true;
    gnome.gnome-keyring.enable = true;
    power-profiles-daemon.enable = true;
    intel-lpmd.enable = true;
    accounts-daemon.enable = true;
  };
  systemd.tmpfiles.rules = [ "d /var/lib/whiteout-models 0750 ollama ollama -" ];
  security.polkit.enable = true;
  environment.systemPackages = [
    zen
    (pkgs.writeShellScriptBin "zen-browser" ''exec ${zen}/bin/zen-beta "$@"'')
    (pkgs.writeShellScriptBin "whiteout-check" ''
      exec ${pkgs.python3}/bin/python3 -I ${../tools/whiteout-check.py} ${inputs.machine}/layout.json
    '')
    (pkgs.writeShellScriptBin "whiteout-rebuild" (builtins.readFile ../rebuild))
  ];
}
