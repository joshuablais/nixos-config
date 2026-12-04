{
  config,
  lib,
  pkgs,
  ...
}:
{
  boot.kernelPackages = pkgs.linuxPackages_latest; # new Intel silicon: newer kernel = better xe/i915 + PM

  hardware.cpu.intel.updateMicrocode = true;
  hardware.enableRedistributableFirmware = true;

  services = {
    power-profiles-daemon.enable = true; # GNOME default; do NOT also enable TLP
    thermald.enable = true;
    fwupd.enable = true;
    fprintd.enable = true;
    upower = {
      enable = true;
      percentageLow = 15;
      percentageCritical = 5;
      percentageAction = 3;
      criticalPowerAction = "PowerOff"; # "Hibernate" only with swap >= RAM + resumeDevice
    };
  };

  # Intel iGPU drives the panel; VA-API/QSV for decode/encode
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver
      vpl-gpu-rt
    ];
  };

  # NVIDIA dGPU: asleep unless explicitly asked for
  services.xserver.videoDrivers = [ "nvidia" ]; # loads the module, even on Wayland
  hardware.nvidia = {
    open = true; # required for Blackwell-generation GPUs
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = true; # RTD3: dGPU fully powers off when idle
    package = config.boot.kernelPackages.nvidiaPackages.latest;
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true; # gives you `nvidia-offload <cmd>`
      intelBusId = "PCI:0:2:0"; # verify: lspci | grep -E 'VGA|3D'
      nvidiaBusId = "PCI:1:0:0"; # lspci is HEX, Nix wants DECIMAL
    };
  };

  environment.systemPackages = with pkgs; [
    powertop
    lm_sensors
    pciutils
    usbutils
  ];
}
