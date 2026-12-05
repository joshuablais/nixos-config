{
  config,
  lib,
  pkgs,
  ...
}:

let
  # Resolve can't run as a native Wayland app, and it has to run on the
  # NVIDIA GPU so CUDA and the UI share a GPU. Launch it with `resolve`.
  resolve = pkgs.writeShellScriptBin "resolve" ''
    export QT_QPA_PLATFORM=xcb
    exec nvidia-offload ${pkgs.davinci-resolve-studio}/bin/davinci-resolve-studio "$@"
  '';
in
{
  imports = [
    ./hardware-configuration.nix
    ./hardware-overrides.nix
    ./gnome.nix
    ../../profiles/workstation.nix
  ];

  # ── Boot ────────────────────────────────────────────────────────────
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };
  boot.kernel.sysctl."vm.swappiness" = 180;

  # ── Storage ─────────────────────────────────────────────────────────
  fileSystems."/".options = [
    "compress=zstd:1"
    "noatime"
  ]; # appended to the generated options
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
  };

  # ── Networking ──────────────────────────────────────────────────────
  networking.hostName = "p14s";
  networking.networkmanager.enable = true;

  services.resolved.enable = true;
  networking.networkmanager.dns = "systemd-resolved";

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  # ── Locale ──────────────────────────────────────────────────────────
  time.timeZone = "America/Edmonton";
  i18n.defaultLocale = "en_CA.UTF-8";

  # ── Desktop ─────────────────────────────────────────────────────────
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  services.printing.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };

  # ── Guix: daemon here, userland in Guix Home ────────────────────────
  services.guix = {
    enable = true;
    gc.enable = true;
  };

  # Put Guix Home and the pulled Guix ahead of system paths for every session,
  # including GDM/Wayland sessions that never source ~/.profile.
  environment.profiles = lib.mkBefore [
    "$HOME/.config/guix/current"
  ];

  # ── Containers: CUDA in podman (davincibox fallback, ML work) ───────
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
  };
  hardware.nvidia-container-toolkit.enable = true; # CDI: --device nvidia.com/gpu=all

  # ── kmonad: run manually (`kmon`); config managed by home-manager ───
  hardware.uinput.enable = true;

  # ── User ────────────────────────────────────────────────────────────
  users.users.joshua = {
    isNormalUser = true;
    description = "Joshua";
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "input"
      "uinput"
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBHOhKWVw7qSIftvEZzjPkbxbRizHe3LVmmQ/xaT78F8 joshua@logos-202604" # ← your key
    ];
  };

  # ── System packages: only what needs the GPU driver or must exist for rescue ─
  environment.systemPackages = with pkgs; [
    git
    neovim
    nvtopPackages.full
    resolve
    pass
    kmonad
  ];

  # ── Nix ─────────────────────────────────────────────────────────────
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  home-manager.users.joshua.home.stateVersion = "26.11";
  system.stateVersion = "26.11";
}
