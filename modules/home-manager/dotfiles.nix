{ config, ... }:

let
  mkOutOfStoreSymlink = path: config.lib.file.mkOutOfStoreSymlink path;
  configDir = "${config.home.homeDirectory}/nixos-config/dotfiles";
in
{
  home.file = {
    ".config/bat".source = mkOutOfStoreSymlink "${configDir}/bat";
    ".config/btop".source = mkOutOfStoreSymlink "${configDir}/btop";
    ".config/emacs".source = mkOutOfStoreSymlink "${configDir}/emacs";
    ".config/gowall".source = mkOutOfStoreSymlink "${configDir}/gowall";
    ".config/sway".source = mkOutOfStoreSymlink "${configDir}/sway";
    ".config/noctalia".source = mkOutOfStoreSymlink "${configDir}/noctalia";
    ".config/kitty".source = mkOutOfStoreSymlink "${configDir}/kitty";
    ".config/mpd".source = mkOutOfStoreSymlink "${configDir}/mpd";
    ".config/mpv".source = mkOutOfStoreSymlink "${configDir}/mpv";
    ".config/starship.toml".source = mkOutOfStoreSymlink "${configDir}/starship/starship.toml";
    ".config/tmux/plugins".source = mkOutOfStoreSymlink "${configDir}/tmux/plugins";
    ".config/wl-kbptr".source = mkOutOfStoreSymlink "${configDir}/wl-kbptr";
    ".config/yt-dlp".source = mkOutOfStoreSymlink "${configDir}/yt-dlp";
    ".config/zathura".source = mkOutOfStoreSymlink "${configDir}/zathura";
    ".tmux.conf".source = mkOutOfStoreSymlink "${configDir}/tmux/.tmux.conf";
    ".zshrc".source = mkOutOfStoreSymlink "${configDir}/zsh/.zshrc";
    ".zprofile".source = mkOutOfStoreSymlink "${configDir}/zsh/.zprofile";
    # Thunderbird theming
    ".thunderbird/w2wlpdok.default/chrome".source =
      mkOutOfStoreSymlink "${configDir}/thunderbird/chrome";
  };
}
