{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

{
  imports = [
    inputs.stylix.homeModules.stylix
    ./atuin.nix
    ./dotfiles.nix
    ./emacs.nix
    ./firefox.nix
    ./gpg.nix
    ./media.nix
    ./theming.nix
    ./xdg.nix
  ];

  # Let home-manager manage itself
  programs.home-manager.enable = true;

  programs.nix-index = {
    enable = true;
    enableBashIntegration = true;
  };
}
