# Home Manager settings for the existing home and for fresh accounts.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  files = ../dotfiles/personal;
  home = config.home.homeDirectory;
  ghHelper = {
    helper = [
      ""
      "${pkgs.gh}/bin/gh auth git-credential"
    ];
  };

  # Build the user's customized 3D fetch utility from its original upstream
  # revision instead of relying on the old locally linked Arch binary.
  customFetch = pkgs.stdenv.mkDerivation {
    pname = "whiteout-fetch";
    version = "2.3.0-unstable-1e0f767";
    src = pkgs.fetchurl {
      url = "https://codeload.github.com/areofyl/fetch/tar.gz/1e0f767be4129976d4bece808b0110dd39ea66d7";
      name = "fetch-1e0f767.tar.gz";
      hash = "sha256-bNvKfXm97Tbs9Dy5MN+khMF+sYaU8rNg8m+TOtSMcNk=";
    };
    patches = [ (files + "/fastfetch-style.patch") ];
    makeFlags = [ "PREFIX=$(out)" ];
    postInstall = ''
      install -Dm644 LICENSE "$out/share/licenses/whiteout-fetch/LICENSE"
    '';
    meta.license = lib.licenses.isc;
  };

  # The application launchers in the preserved home previously pointed into
  # /usr/bin. Home Manager backs up these files on the first switch.
  bambu = pkgs.writeShellScript "bambu-studio" ''
    export WEBKIT_DISABLE_DMABUF_RENDERER=1
    exec ${lib.getExe pkgs.bambu-studio} "$@"
  '';
  vesktop = pkgs.writeShellScript "vesktop" ''
    exec ${lib.getExe pkgs.vesktop} --ozone-platform-hint=auto --enable-features=WaylandWindowDecorations "$@"
  '';
  beeper = pkgs.writeShellScript "beeper" ''
    exec ${lib.getExe pkgs.beeper} --ozone-platform-hint=auto "$@"
  '';
  flatpaks = pkgs.writeShellScript "whiteout-flatpaks" ''
    export PATH=${
      lib.makeBinPath [
        pkgs.flatpak
        pkgs.coreutils
      ]
    }:$PATH
    ${builtins.readFile (files + "/flatpaks.sh")}
  '';
in
{
  imports = [ (import ./preferences.nix { }) ];

  home.packages = with pkgs; [
    (pkgs.callPackage ../packages/gaussian.nix { })
    customFetch
    fastfetch
    lsd
    tty-clock
    zsh-completions
  ];

  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    documents = home;
  };

  home.sessionVariables.PNPM_HOME = "${home}/.local/share/pnpm";
  home.sessionPath = [
    "${home}/.local/bin"
    "${home}/.local/share/pnpm/bin"
    "${home}/.dotnet/tools"
  ];

  programs.git = {
    enable = true;
    settings.credential = {
      "https://github.com" = ghHelper;
      "https://gist.github.com" = ghHelper;
    };
  };

  programs.zsh = {
    enable = true;
    dotDir = home;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    oh-my-zsh = {
      enable = true;
      plugins = [ "git" ];
    };
    history = {
      append = true;
      size = 10000;
      save = 10000;
      path = "${home}/.zsh_history";
    };
    shellAliases = {
      ls = "lsd";
      ll = "lsd -tlFh";
      clock = "tty-clock -sxtc";
      fetch = "fetch -l nixos";
      bambu = "WEBKIT_DISABLE_COMPOSITING_MODE=1 ${bambu}";
      dotfiles = "git --git-dir=$HOME/.dotfiles/ --work-tree=$HOME";
    };
    initContent = lib.mkMerge [
      (lib.mkOrder 450 ''
        if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
          source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
        fi
      '')
      (lib.mkOrder 900 ''
        source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme
      '')
      (builtins.readFile (files + "/zsh-init.zsh"))
    ];
  };
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  home.file = {
    ".p10k.zsh".source = files + "/p10k.zsh";
    ".local/bin/bambu-studio".source = bambu;
    ".local/bin/vesktop".source = vesktop;
    ".local/bin/beeper".source = beeper;
    ".local/bin/fetch".source = "${customFetch}/bin/fetch";
  };
  xdg.dataFile = {
    "applications/onlyoffice-desktopeditors.desktop".source =
      files + "/onlyoffice-desktopeditors.desktop";
    "applications/vesktop.desktop".text = ''
      [Desktop Entry]
      Name=Vesktop
      Exec=${vesktop} %U
      Icon=vesktop
      Type=Application
      Categories=Network;InstantMessaging;
      StartupWMClass=vesktop
      Terminal=false
    '';
    "applications/BambuStudio.desktop".text = ''
      [Desktop Entry]
      Name=BambuStudio
      Exec=${bambu} %U
      Icon=BambuStudio
      Type=Application
      Categories=Utility;
      MimeType=x-scheme-handler/bambustudio;model/stl;application/vnd.ms-3mfdocument;application/prs.wavefront-obj;application/x-amf;
    '';
  };

  # Network loss never blocks activation or the desktop login. The service
  # retries failed downloads and checks for any missing apps at each login.
  systemd.user.services.whiteout-flatpaks = {
    Unit = {
      Description = "Install missing Whiteout Flathub apps";
      StartLimitIntervalSec = 3600;
      StartLimitBurst = 5;
    };
    Service = {
      Type = "exec";
      ExecStart = "${flatpaks}";
      Restart = "on-failure";
      RestartSec = "5min";
      RuntimeMaxSec = "60min";
    };
    Install.WantedBy = [ "default.target" ];
  };
}
