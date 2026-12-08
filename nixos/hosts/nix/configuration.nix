# hosts/nix/configuration.nix

{ pkgs, config, ... }:

{

  audio.enable = true;
  keyb.enable = true;
  thunar.enable = true;
  style.enable = true;

  boot.kernelPackages = pkgs.linuxPackages;

  networking.hostName = "nix";

  # nvidia requires allowUnfree, which is done in the flake.nix in this set up

  hardware.graphics = {
    enable = true;
    enable32Bit = true; # Recommended for gaming / Steam
  };

  # Load nvidia driver for Xorg and Wayland
  services.xserver.videoDrivers = ["nvidia"];

  hardware.nvidia = {

    # Modesetting is required.
    modesetting.enable = true;

    # Nvidia power management. Experimental, and can cause sleep/suspend to fail.
    # Enable this if you have graphical corruption issues or application crashes after waking
    # up from sleep. This fixes it by saving the entire VRAM memory to /tmp/ instead
    # of just the bare essentials.
    powerManagement.enable = true;

    # Fine-grained power management. Turns off GPU when not in use.
    # Experimental and only works on modern Nvidia GPUs (Turing or newer).
    powerManagement.finegrained = false;

    # Use the NVidia open source kernel module (not to be confused with the
    # independent third-party "nouveau" open source driver).
    # Support is limited to the Turing and later architectures. Full list of
    # supported GPUs is at:
    # https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus
    # Only available from driver 515.43.04+
    open = true;

    # Enable the Nvidia settings menu,
	# accessible via `nvidia-settings`.
    nvidiaSettings = true;

    # Optionally, you may need to select the appropriate driver version for your specific GPU.
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };


  # turns off dock controller deep sleep to reduce time for monitor initialization on docking stations
  boot.kernelParams = [ "pcie_aspm=off" ];

  system.stateVersion = "24.11"; # Did you read the comment?
}

