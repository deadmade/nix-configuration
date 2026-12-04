{
  hardware.bluetooth.enable = true;
  hardware.bluetooth = {
    settings = {
      General = {
        Experimental = true;
      };
    };
    powerOnBoot = true;
  };

  services.blueman.enable = true;
}
