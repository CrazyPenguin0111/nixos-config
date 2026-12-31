# User applications and development tools. The desktop, drivers, system
# services, Steam/Proton and per-user shell each live in their own modules.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # combinePackages uses the first SDK for the host executable. That host
  # needs to be the newest version or it may not see newer target packs.
  dotnet = pkgs.dotnetCorePackages.combinePackages [
    pkgs.dotnet-sdk_11
    pkgs.dotnet-aspnetcore_10
    pkgs.dotnet-sdk_9
  ];
  cuda = pkgs.cudaPackages.cudatoolkit;
  python = pkgs.python3.withPackages (
    p: with p; [
      dbus-python
      defusedxml
      evdev
      httpx
      matplotlib
      numpy
      packaging
      pillow
      pip
      psutil
      pycairo
      pygobject3
      pyqt5
      pyserial
      pyyaml
      reportlab
      requests
      setuptools
      wheel
    ]
  );
in
{
  # Match archlinux-java's default, with the other JDK accessible by
  # JAVA_21_HOME. It stays off PATH to avoid conflicting java/javac links.
  programs.java = {
    enable = true;
    package = pkgs.jdk8;
  };
  # Keep the Arch toolchain path for projects that hard-code /opt/cuda.
  # Point at the current generation, leaving any existing directory intact.
  environment.etc."cuda".source = cuda;
  systemd.tmpfiles.rules = [ "L /opt/cuda - - - - /etc/cuda" ];
  environment.variables = {
    JAVA_21_HOME = pkgs.jdk21.home;
    DOTNET_ROOT = "${dotnet}/share/dotnet";
    CUDA_HOME = "${cuda}";
    CUDA_PATH = "${cuda}";
    # NVCC resolves symlinks to its own package. Supply the headers and
    # libraries that Nix splits out into separate derivations.
    NVCC_PREPEND_FLAGS = "-I${cuda}/include -L${cuda}/lib";
    NVCC_CCBIN = "${pkgs.cudaPackages.backendStdenv.cc}/bin/g++";
  };

  # Let separately downloaded Linux binaries (including development tools)
  # find their libraries without changing LD_LIBRARY_PATH for Nix packages.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      alsa-lib
      cairo
      cups
      dbus
      expat
      fontconfig
      freetype
      gdk-pixbuf
      glib
      gtk3
      icu
      krb5
      libGL
      libdrm
      libgbm
      libnotify
      libpulseaudio
      libsecret
      libunwind
      libuuid
      libva
      libx11
      libxcb
      libxcomposite
      libxcursor
      libxdamage
      libxext
      libxfixes
      libxi
      libxkbcommon
      libxrandr
      libxrender
      libxscrnsaver
      ncurses
      nspr
      nss
      pango
      sqlite
      vulkan-loader
      wayland
    ];
  };

  # Same KMS helper the current gsr-kms-server package provides.
  programs.gpu-screen-recorder.enable = true;

  fonts.packages = with pkgs; [
    cantarell-fonts
    dejavu_fonts
    font-awesome
    liberation_ttf
    nerd-fonts.meslo-lg
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    open-sans
    powerline-fonts
    ttf-bitstream-vera
  ];

  environment.systemPackages = with pkgs; [
    # Browsing, chat, productivity and AI clients.
    beeper
    chatgpt
    codex
    deepseek-harness
    discord
    firefox
    onlyoffice-desktopeditors
    slack
    teams-for-linux
    vesktop
    zapzap

    # Multimedia, printing/design, science and office utilities.
    bambu-studio
    cava
    celluloid
    cliphist
    eog
    ffmpeg
    ffmpegthumbnailer
    file-roller
    filezilla
    ghostscript
    guvcview
    imagemagick
    inkscape
    kdePackages.kdenlive
    kdePackages.ktorrent
    libdvdcss
    libgsf
    libopenraw
    mpv
    nwg-look
    pavucontrol
    poppler-utils
    pymol
    rockbox-utility
    spicetify-cli
    (pkgs.callPackage ../packages/spotify.nix { })
    vlc
    (pkgs.callPackage ../packages/ytmdesktop.nix { })
    gst_all_1.gstreamer
    gst_all_1.gst-libav
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-ugly

    # Gaming clients, controllers, streaming, benchmarks and video tools.
    bottles
    fvs2
    geekbench
    jstest-gtk
    mangohud
    moonlight-qt
    phoronix-test-suite
    prismlauncher
    r2modman
    sc-controller
    wineWow64Packages.stable
    winetricks
    xivlauncher

    # Terminal apps, editors, source control and command-line essentials.
    alacritty
    asciiquarium
    bat
    btop
    cmatrix
    curl
    diffutils
    duf
    eza
    fd
    gh
    git
    gitleaks
    glances
    gnupg
    inxi
    jq
    kdePackages.kate
    kitty
    less
    lsof
    man-pages
    meld
    micro
    nano
    nano-syntax-highlighting
    ncdu
    neovim
    nvtop
    perl
    plocate
    pv
    ripgrep
    rsync
    screen
    tealdeer
    texinfo
    tmux
    unrar
    unzip
    vim
    wget
    which
    xz
    yazi
    zip
    zstd

    # Toolchains. Use packaged Rust tools so a fresh account can build
    # immediately, without rustup downloading a default toolchain.
    autoconf
    automake
    binutils
    bison
    cargo
    (lib.lowPrio clang)
    clippy
    cmake
    cuda
    dotnet
    flex
    gcc
    gdb
    gettext
    gnumake
    go
    libtool
    lld
    meson
    ninja
    nodejs_22
    openssl
    patch
    patchelf
    pkg-config
    pnpm
    pycharm
    python
    rider
    rust-analyzer
    rust-bindgen
    rustc
    rustfmt
    uv
    yarn

    # Network clients. Installing a daemon executable here does not start it.
    bind
    bluetui
    caddy
    cloudflared
    dnsmasq
    ethtool
    # The release test harness cannot locate its own libnix-*.rlib to
    # recompile an isolated Rust panic fixture. Keep all other checks.
    (gpclient.overrideAttrs (old: {
      checkFlags = (old.checkFlags or [ ]) ++ [
        "--skip=dashboard::tests::actual_panic_hook_restores_terminal_with_panic_abort"
      ];
    }))
    gpauth
    inetutils
    iwd
    mailutils
    nfs-utils
    openconnect
    openvpn
    waypipe
    xl2tpd

    # Hardware diagnostics, partitioning tools and filesystem maintenance.
    alsa-utils
    btrfs-assistant
    btrfs-progs
    clinfo
    config.boot.kernelPackages.cpupower
    cryptsetup
    dmidecode
    dmraid
    dosfstools
    e2fsprogs
    efibootmgr
    efitools
    evtest
    exfatprogs
    f2fs-tools
    fsarchiver
    hdparm
    hwinfo
    i2c-tools
    jfsutils
    kdePackages.partitionmanager
    lsb-release
    lsscsi
    lvm2
    mdadm
    mesa-demos
    mtools
    nilfs-utils
    os-prober
    parted
    pciutils
    sg3_utils
    smartmontools
    sysfsutils
    usb-modeswitch
    usbutils
    vulkan-tools
    xfsprogs
  ];
}
