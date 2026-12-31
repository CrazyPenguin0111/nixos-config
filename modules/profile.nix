# Import this module into an existing NixOS host with its own hardware config.
{ inputs }:
{ config, lib, pkgs, ... }:
let
  username = config.whiteout.user;
  zen = import ../packages/zen.nix {
    inherit pkgs;
    inherit (inputs) zen-browser;
  };
in
{
  imports = [
    inputs.home-manager.nixosModules.home-manager
    (import ./desktop.nix { inherit pkgs username; })
  ];
  options.whiteout.user = lib.mkOption {
    type = lib.types.str;
    description = "Existing local user who will receive the desktop settings.";
  };
  config = {
    environment.systemPackages = [
      pkgs.kitty
      pkgs.wireplumber
      pkgs.playerctl
      zen
      (pkgs.writeShellScriptBin "zen-browser" ''exec ${zen}/bin/zen-beta "$@"'')
    ];
    home-manager.users.${username}.imports = [
      (import ../home/desktop.nix { portable = true; })
      (import ../home/preferences.nix { portable = true; })
    ];
  };
}
