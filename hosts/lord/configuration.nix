{ config, lib, pkgs, ... }:

let
  # Resolve can't run as a native Wayland app, and it has to run on the
  # NVIDIA GPU so CUDA and the UI share a GPU. Launch it with `resolve`.
  resolve = pkgs.writeShellScriptBin "resolve" ''
    export QT_QPA_PLATFORM=xcb
    exec nvidia-offload ${pkgs.davinci-resolve-studio}/bin/davinci-resolve-studio "$@"
  '';
in
{
  imports = [ ./hardware-configuration.nix ];

  # ── Boot ────────────────────────────────────────────────────────────
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;   # Panther Lake needs a current kernel

  # ── Firmware & CPU ──────────────────────────────────────────────────
  hardware.enableRedistributableFirmware = true;     # linux-firmware, sof-firmware (audio), GSP
  hardware.cpu.intel.updateMicrocode = true;
  services.fwupd.enable = true;                      # Lenovo BIOS/EC/NVMe updates via LVFS

  # ── Graphics: Intel iGPU drives the desktop, NVIDIA sleeps until asked ─
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver   # VA-API video decode/encode on the iGPU
      vpl-gpu-rt           # oneVPL / QSV
    ];
  };

  services.xserver.videoDrivers = [ "nvidia" ];      # also blacklists nouveau

  hardware.nvidia = {
    open = true;                                     # Blackwell requires the open kernel module
    package = config.boot.kernelPackages.nvidiaPackages.stable;
    modesetting.enable = true;
    powerManagement.enable = true;                   # save/restore VRAM across suspend
    powerManagement.finegrained = true;              # runtime D3cold when idle
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;               # provides `nvidia-offload`
      intelBusId  = "PCI:0:2:0";                     # 0000:00:02.0
      nvidiaBusId = "PCI:1:0:0";                     # 0000:01:00.0
    };
  };

  # ── Power & thermals ────────────────────────────────────────────────
  # GNOME already enables power-profiles-daemon. Don't add TLP; the two conflict.
  services.thermald.enable = true;

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
  };
  boot.kernel.sysctl."vm.swappiness" = 180;

  services.fprintd.enable = true;

  # ── Storage ─────────────────────────────────────────────────────────
  fileSystems."/".options = [ "compress=zstd:1" "noatime" ];   # appended to the generated options
  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
  };

  # ── Networking ──────────────────────────────────────────────────────
  networking.hostName = "p14s";
  networking.networkmanager.enable = true;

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
  services.xserver.xkb = { layout = "us"; variant = ""; };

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
    "$HOME/.guix-home/profile"
  ];

  # ── Containers: CUDA in podman (davincibox fallback, ML work) ───────
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
  };
  hardware.nvidia-container-toolkit.enable = true;   # CDI: --device nvidia.com/gpu=all

  # ── kmonad: kernel side only; the binary and config live in Guix Home ─
  hardware.uinput.enable = true;

  # ── User ────────────────────────────────────────────────────────────
  users.users.joshua = {
    isNormalUser = true;
    description = "Joshua";
    shell = pkgs.bash;                               # login shell from the system; Guix Home owns .bashrc
    extraGroups = [ "wheel" "networkmanager" "video" "input" "uinput" ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBHOhKWVw7qSIftvEZzjPkbxbRizHe3LVmmQ/xaT78F8 joshua@logos-202604"       # ← your key
    ];
  };

  # ── System packages: only what needs the GPU driver or must exist for rescue ─
  nixpkgs.config.allowUnfree = true;
  environment.systemPackages = with pkgs; [
    git
    neovim
    pciutils
    powertop
    nvtopPackages.full
    ungoogled-chromium
    resolve
    pass
    kmonad
  ];

  # ── Nix ─────────────────────────────────────────────────────────────
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  system.stateVersion = "26.11";   # never change
}
