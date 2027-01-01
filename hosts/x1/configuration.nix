{ config, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ../shared/input.nix
      ../shared/avahi.nix
      ../shared/nix-gc.nix
      ../../desktops/gnome
      ../../desktops/kde
      ../../desktops/hyprland/system.nix
      ../shared/nordvpn.nix
    ];

  # The system IBus wrapper fixes IBUS_COMPONENT_PATH at build time.
  i18n.inputMethod.ibus.engines = [ (import ./meltype.nix { inherit pkgs; }) ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # NVIDIA 595 does not build against Linux 7.2 yet. Keep x1 on the supported
  # 6.12 LTS kernel rather than tracking the newest kernel API.
  boot.kernelPackages = pkgs.linuxPackages_6_12;

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  swapDevices = [
    {
      device = "/swapfile";
      size = 32 * 1024; # MiB
    }
  ];

  networking.hostName = "x1"; # Define your hostname.

  # Enable Docker Engine for local development containers.
  virtualisation.docker.enable = true;

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Asia/Tokyo";

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us,jp";
    options = "grp:win_ctrl_toggle";
  };

  services.tailscale = {
    enable = true;
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # The internal panel is wired to Intel while the external DP ports are wired
  # to the Turing NVIDIA GPU. Use NVIDIA's driver with DRM kernel modesetting
  # so KWin can compose a single Wayland desktop across both GPUs.
  hardware.graphics.enable = true;
  services.xserver.videoDrivers = [ "modesetting" "nvidia" ];
  hardware.nvidia = {
    modesetting.enable = true;
    # The open kernel module in 595.71.05 does not build against Linux 7.2.1.
    # Use NVIDIA's compatible proprietary module; Wayland KMS support remains
    # enabled through the setting above.
    open = false;
    # Preserve GPU memory and run NVIDIA's suspend/resume hooks so KWin's
    # graphics allocations survive sleep with the proprietary driver.
    powerManagement.enable = true;
  };

  # GDM presents every installed desktop session at login. Keep this choice
  # local to x1; individual desktop modules only enable their own session.
  services.displayManager.gdm.enable = true;

  home-manager.users.hoge.imports = [
    ../../modules/dev_modules/moov.nix
    ../../modules/dev_modules/android.nix
    ../../desktops/gnome/home.nix
    ../../desktops/kde/home.nix
    ../../desktops/hyprland/default.nix
  ];

  # Use the NixOS portal definitions for all installed desktop sessions.
  home-manager.users.hoge.wayland.windowManager.hyprland.portalPackage = null;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.hoge = {
    isNormalUser = true;
    description = "hoge";
    extraGroups = [ "networkmanager" "wheel" "docker" "kvm" ];
    packages = with pkgs; [
    ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    android-tools
  ];


  system.stateVersion = "26.05"; # Did you read the comment?

  # dynamic binary
  programs.nix-ld.enable = true;
  
  nix.settings.experimental-features = [ "nix-command" "flakes" ];
}
