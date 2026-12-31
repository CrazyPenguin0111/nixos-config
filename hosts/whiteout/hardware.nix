{ pkgs, modulesPath, inputs, ... }:
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];
  boot = {
    kernelPackages = pkgs.linuxPackages_latest;
    kernelParams = [
      "quiet"
      "nowatchdog"
    ];
    kernelModules = [
      "kvm-intel"
      "i2c-i801"
    ];
    initrd.availableKernelModules = [
      "vmd"
      "nvme"
      "xhci_pci"
      "ahci"
      "usb_storage"
      "sd_mod"
      "usbhid"
      "uas"
    ];
    plymouth.enable = true;
  };
  hardware = {
    enableRedistributableFirmware = true;
    cpu.intel.updateMicrocode = true;
    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
    i2c.enable = true;
    xpadneo.enable = true;
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = [ pkgs.nvidia-vaapi-driver ];
    };
    nvidia = {
      open = true; # Required for the RTX 5080.
      branch = "latest";
      modesetting.enable = true;
      powerManagement.enable = true;
      nvidiaSettings = true;
    };
  };
  services.xserver.videoDrivers = [ "nvidia" ];
  services.lact.enable = true;
  environment.sessionVariables = {
    GBM_BACKEND = "nvidia-drm";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    ENABLE_VMM_TRACKER = "1";
  };
  services.printing = {
    enable = true;
    drivers = [ pkgs.hplip ];
    cups-pdf.enable = true;
  };
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };
  hardware.printers = {
    ensureDefaultPrinter = "HP_ENVY_Pro_6400";
    ensurePrinters = [
      {
        name = "HP_ENVY_Pro_6400";
        deviceUri = (builtins.fromJSON (builtins.readFile (inputs.machine + "/printer.json"))).deviceUri;
        model = "everywhere";
      }
    ];
  };
  # Use the existing user's OpenRGB profiles. No competing root SDK server.
  services.udev.packages = [ pkgs.openrgb ];
  environment.systemPackages = [ pkgs.openrgb ];
}
