{ config, pkgs, ... }:
{
  imports = [
    ./applications.nix
    ./audio.nix
    # ./backup.nix
    # Comment this out in free time
    # ./blocklist.nix
    # Comment this out for no distractions:
    ./distractions.nix
    ./bluetooth.nix
    ./boot.nix
    ./browsers.nix
    ./communication.nix
    # ./display-manager.nix
    ./email.nix
    ./fonts.nix
    # ./gaming.nix
    # ./sway.nix
    # ./kmonad.nix
    ./networking.nix
    ./kitty.nix
    # ./power.nix
    ./printing.nix
    ./usb.nix
    ./udev.nix
    ./storage.nix
    ./theming.nix
    ./virtualisation.nix
  ];
}
