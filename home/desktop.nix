{ portable ? false }:
{ lib, pkgs, ... }:

{
  home.sessionVariables = {
    XCURSOR_THEME = "Qogir-Ubuntu-white-cursors";
    XCURSOR_SIZE = "24";
  };

  xdg.terminal-exec = {
    enable = true;
    settings.umbriel = [ "kitty.desktop" ];
  };

  # GTK and the Noctalia plugins edit their own files. Keep local copies
  # writable, even when an existing home has its own settings and accounts.
  home.activation.whiteoutDesktop = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${pkgs.python3}/bin/python3 -I ${../dotfiles/desktop}/activate.py ${lib.optionalString portable "--portable"}
  '';
}
