{ config, inputs, lib, ... }:
let
  layout = builtins.fromJSON (builtins.readFile (inputs.machine + "/layout.json"));
  part = id: "/dev/disk/by-partuuid/${id}";
  homeMembers = map part (layout.home.members ++ [ layout.home.extra ]);
in
{
  catppuccin = {
    sources.limine = "${inputs.catppuccin-limine}/themes";
    limine = {
      enable = true;
      flavor = "mocha";
    };
  };

  boot = {
    loader = {
      # Use Limine's own UEFI entry. Leave the firmware fallback path alone.
      limine = {
        enable = true;
        efiSupport = true;
        efiInstallAsRemovable = false;
        maxGenerations = 6;
        # Limine draws its heading and key hints outside the terminal palette.
        style.interface = lib.mkIf (config.catppuccin.limine.flavor == "mocha") {
          brandingColor = "CBA6F7";
          helpColor = "89B4FA";
          helpColorBright = "A6E3A1";
        };
      };
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/boot";
      };
      timeout = 4;
    };
    supportedFilesystems = [
      "btrfs"
      "vfat"
    ];
    tmp.useTmpfs = true;
  };
  fileSystems = {
    "/" = {
      device = "/dev/disk/by-uuid/${layout.root.uuid}";
      fsType = "btrfs";
      options = [
        "subvol=${layout.root.subvolume}"
        "noatime"
        "compress=zstd:1"
      ];
    };
    "/boot" = {
      device = part layout.boot.partuuid;
      fsType = "vfat";
      options = [ "umask=0077" ];
    };
    # One filesystem spanning *two* NVMe drives. Wait for all three members.
    # Never fall back to a degraded mount or to an empty local home.
    "/home" = {
      device = "/dev/disk/by-uuid/${layout.home.uuid}";
      fsType = "btrfs";
      options = [
        "subvolid=5"
        "relatime"
        "ssd"
        "discard=async"
      ]
      ++ map (p: "x-systemd.requires=${p}") homeMembers
      ++ map (p: "device=${p}") homeMembers;
    };
  };
  swapDevices = [ ];
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 100;
  };
  services.fstrim.enable = true;
}
