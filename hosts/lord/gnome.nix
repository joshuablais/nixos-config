{ pkgs, ... }:

let
  conf = "/home/joshua/nixos-config/dotfiles/gnome/gnome.conf";
  portal = pkgs.callPackage ../../pkgs/portal { };
  app =
    name: runtimeInputs: text:
    pkgs.writeShellApplication { inherit name runtimeInputs text; };

  autostart = name: exec: {
    "xdg/autostart/${name}.desktop".text = ''
      [Desktop Entry]
      Type=Application
      Name=${name}
      Exec=${exec}
    '';
  };
in
{
environment.systemPackages = with pkgs; [
  gnome-shell-extensions # user-theme, auto-move-windows
]
++ (with gnomeExtensions; [
  color-picker
  grand-theft-focus
  notification-banner-re-reloaded
  panel-date-format
  shotzy
  transparent-top-bar-adjustable-transparency
])
    (app "emacs-frame" [ ] ''exec emacsclient -c -n -a "" -e "$1"'')

    (app "ocr" [ portal tesseract wl-clipboard ] ''
      f=$(portal shot)
      tesseract "$f" - 2>/dev/null | wl-copy
      rm -f "$f"
    '')

    (app "color-pick" [ portal wl-clipboard ] ''
      portal color | tr -d '\n' | wl-copy
    '')

    # File wins. Shortcut subtree is reset first so deleted shortcuts don't linger.
    (app "gnome-apply" [ dconf ] ''
      dconf reset -f /org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/
      dconf load / < "''${1:-${conf}}"
    '')

    # Live value differs from the file → print both. Copy what you want to keep back into the file.
    (app "gnome-drift" [ dconf gawk ] ''
      awk '/^\[/ { sec = substr($0, 2, length($0) - 2); next }
           /^[a-z0-9-]+=/ { i = index($0, "="); print sec "\t" substr($0, 1, i - 1) "\t" substr($0, i + 1) }' \
        "''${1:-${conf}}" |
      while IFS=$'\t' read -r sec key want; do
        have=$(dconf read "/$sec/$key")
        if [[ "$have" != "$want" ]]; then
          printf '/%s/%s\n  conf: %s\n  live: %s\n' "$sec" "$key" "$want" "''${have:-<schema default>}"
        fi
      done
    '')
  ];

  environment.etc = autostart "chromium" "chromium" // autostart "thunderbird" "thunderbird";

  systemd.user.services.mpdris2-rs = {
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig.ExecStart = "${pkgs.mpdris2-rs}/bin/mpdris2-rs -n";
  };
}
