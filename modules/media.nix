{ ... }:
{
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa = {
      enable = true;
      support32Bit = true;
    };
    pulse.enable = true;
    extraConfig.pipewire."80-whiteout"."context.properties" = {
      "default.clock.min-quantum" = 1024;
      "default.clock.max-quantum" = 2048;
    };
    wireplumber = {
      enable = true;
      extraConfig."60-whiteout"."monitor.alsa.rules" = [
        {
          matches = [ { "node.name" = "~alsa_output.*"; } ];
          actions.update-props."session.suspend-timeout-seconds" = 0;
        }
        {
          matches = [ { "node.name" = "~alsa_output.usb-FIIO_FiiO_K11_R2R.*"; } ];
          actions.update-props."priority.session" = 1800;
        }
        {
          matches = [ { "node.name" = "~alsa_input.usb-AKG_C44-USB_Microphone.*"; } ];
          actions.update-props."priority.session" = 2500;
        }
      ];
    };
  };
  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = false;
  };
}
