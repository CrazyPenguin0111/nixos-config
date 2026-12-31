{ portable ? false }:
{ config, lib, pkgs, ... }:
let
  files = ../dotfiles/personal;
  seedSettings = pkgs.writeShellScript "seed-whiteout-settings" ''
    export PATH=${
      lib.makeBinPath [
        pkgs.coreutils
        pkgs.findutils
        pkgs.gnused
        pkgs.git
      ]
    }
    ${builtins.readFile (files + "/seed-settings.sh")}
  '';
in
{
  home.activation.whiteoutPreferences = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${seedSettings} ${files + "/config"} ${lib.escapeShellArg config.xdg.configHome} ${lib.optionalString portable "--portable"}
  '';
}
