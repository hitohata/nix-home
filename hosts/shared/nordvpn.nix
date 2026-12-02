{ inputs, pkgs, ... }:

{
  # NordVPN is not available in the stable NixOS input yet.
  imports = [
    ({ config, lib, pkgs, ... }@args:
      # The stable manual has no redirect entry for the unstable module's docs.
      builtins.removeAttrs
        (import "${inputs.nixpkgs-unstable}/nixos/modules/services/networking/nordvpn.nix" args)
        [ "meta" ])
  ];

  services.nordvpn = {
    enable = true;
    package = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.nordvpn;
  };

  users.users.hoge.extraGroups = [ "nordvpn" ];
}
