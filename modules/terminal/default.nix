{ lib, inputs, configName, enableTerminal, ... }:
let
  enableRex = configName == "user@x1";
in
{
  imports = [
    ./zellij.nix
    ./ghostty.nix
  ] ++ lib.optional enableRex inputs.rex.homeManagerModules.default;

  # Enable the whole graphical terminal group. Add other emulators here.
  config = lib.mkMerge ([
    (lib.mkIf enableTerminal {
      programs.ghostty.enable = true;
    })
  ] ++ lib.optional enableRex {
    services.rex.enable = true;
  });
}
