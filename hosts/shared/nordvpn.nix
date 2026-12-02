{ inputs, pkgs, ... }:

{
  # NordVPN is not available in the stable NixOS input yet.
  imports = [
    "${inputs.nixpkgs-unstable}/nixos/modules/services/networking/nordvpn.nix"
  ];

  services.nordvpn = {
    enable = true;
    package = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.nordvpn;
  };

  users.users.hoge.extraGroups = [ "nordvpn" ];
}
