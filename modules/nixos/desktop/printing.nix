{pkgs, ...}: {
  services.printing = {
    enable = true;
    browsing = true;
    drivers = [pkgs.cnijfilter2 pkgs.canon-cups-ufr2];
  };

  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
}
