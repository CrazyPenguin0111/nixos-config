{ pkgs, username, ... }:

let
  # Preserve the exact cursor name referenced by GTK and by the cursor picker.
  qogirCursors = pkgs.stdenvNoCC.mkDerivation {
    pname = "qogir-ubuntu-white-cursors";
    version = "2025-02-15";
    src = pkgs.fetchurl {
      name = "qogir-2025-02-15.tar.gz";
      url = "https://codeload.github.com/vinceliuice/Qogir-icon-theme/tar.gz/2025-02-15";
      hash = "sha256-sNB8rVYB4DQaU6Yt8O0RGCO3X8OHQdQ1SGYgpZ+yOe4=";
    };
    installPhase = ''
      mkdir -p "$out/share/icons"
      cp -R src/cursors/dist-Ubuntu-Dark "$out/share/icons/Qogir-Ubuntu-white-cursors"
    '';
  };

  # Both executables come from the same release used by the bar widget on Arch.
  usageBar = pkgs.stdenvNoCC.mkDerivation (final: {
    pname = "ai-usagebar";
    version = "1.64.0";
    src = pkgs.fetchurl {
      url = "https://github.com/akitaonrails/ai-usagebar/releases/download/v${final.version}/ai-usagebar-linux-x86_64.tar.gz";
      hash = "sha256-WcQ0l+IZcdi3d/fuwGjsgDhVWumdjNzdU3eAWZS1Zlw=";
    };
    sourceRoot = ".";
    nativeBuildInputs = [ pkgs.autoPatchelfHook ];
    buildInputs = [ pkgs.stdenv.cc.cc.lib ];
    installPhase = ''
      install -Dm755 -t "$out/bin" ai-usagebar ai-usagebar-tui
      install -Dm644 -t "$out/share/doc/ai-usagebar" README.md config.example.toml
      install -Dm644 LICENSE "$out/share/licenses/ai-usagebar/LICENSE"
    '';
    doInstallCheck = true;
    installCheckPhase = ''
      HOME="$TMPDIR" "$out/bin/ai-usagebar" --version | grep -F "${final.version}"
    '';
    meta = {
      license = pkgs.lib.licenses.mit;
      platforms = [ "x86_64-linux" ];
      mainProgram = "ai-usagebar";
    };
  });

  # A transient Wayland layer hides even a moving pointer until the image
  # freezes. Build the user's helper from source against the system Wayland.
  screenshot = pkgs.stdenv.mkDerivation {
    pname = "noctalia-screenshot";
    version = "1";
    src = ../dotfiles/desktop/screenshot;
    strictDeps = true;
    nativeBuildInputs = [ pkgs.wayland-scanner ];
    buildInputs = [ pkgs.wayland ];
    buildPhase = ''
      layer=${pkgs.wlr-protocols}/share/wlr-protocols/unstable/wlr-layer-shell-unstable-v1.xml
      shell=${pkgs.wayland-protocols}/share/wayland-protocols/stable/xdg-shell/xdg-shell.xml
      wayland-scanner client-header "$layer" wlr-layer-shell-client.h
      wayland-scanner private-code "$layer" layer.c
      wayland-scanner private-code "$shell" shell.c
      "$CC" -O2 guard.c layer.c shell.c -lwayland-client -o noctalia-pointer-guard
    '';
    installPhase = ''
      install -Dm755 noctalia-pointer-guard "$out/libexec/noctalia-pointer-guard"
      mkdir -p "$out/bin"
      substitute noctalia-screenshot "$out/bin/noctalia-screenshot" \
        --replace-fail @python@ ${pkgs.python3}/bin/python3 \
        --replace-fail @noctalia@ ${pkgs.noctalia}/bin/noctalia \
        --replace-fail @umbriel@ ${pkgs.umbriel}/bin/umbriel
      chmod +x "$out/bin/noctalia-screenshot"
    '';
    doInstallCheck = true;
    installCheckPhase = ''
      "$out/bin/noctalia-screenshot" --help >/dev/null
    '';
  };
in
{
  # Umbriel registers the login session, GTK portal and its own capture portal.
  # Umbriel starts the graphical session target. Keep the shell in its own unit
  # so Super+Alt+R can restart it without matching process names or wrappers.
  programs.umbriel.enable = true;
  programs.noctalia = {
    enable = true;
    systemd.enable = true;
  };
  programs.xwayland.enable = true;
  services.displayManager.noctalia-greeter = {
    enable = true;
    settings = {
      session.default = "Umbriel";
      user.default = username;
      appearance.scheme = "Synced";
    };
    # The previous greeter already allowed this user's wallpaper/palette sync.
    # The greeter still requires authentication to start a session.
    passwordlessSyncUsers = [ username ];
  };

  services.blueman.enable = true;

  fonts.packages = with pkgs; [
    adwaita-fonts
    carlito
    nerd-fonts.fantasque-sans-mono
    nerd-fonts.iosevka
    nerd-fonts.jetbrains-mono
  ];

  environment.systemPackages = with pkgs; [
    adw-gtk3
    adwaita-icon-theme
    flat-remix-icon-theme
    qogirCursors
    gsettings-desktop-schemas
    kdePackages.ocean-sound-theme
    dbus
    glib
    libnotify
    libsecret
    procps
    xdg-utils
    xdg-user-dirs
    luciole
    nautilus
    brightnessctl
    nvibrant
    wl-clipboard
    wlr-randr
    screenshot
    slurp
    zenity
    win2xcur
    usageBar
  ];
}
