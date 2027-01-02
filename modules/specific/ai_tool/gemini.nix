{ pkgs, ... }:
let
  gemini = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "gemini-cli";
    version = "0.74.1";
    src = pkgs.fetchurl {
      url = "https://github.com/google-gemini/gemini-cli/releases/download/v${version}/gemini-cli-bundle.zip";
      hash = "sha256-fTw1ipk8tSbJbhjVDL6lQo8ZL5J900nVr5/eWS/zdxs=";
    };

    nativeBuildInputs = [ pkgs.makeWrapper pkgs.unzip ];
    dontUnpack = true;
    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib/gemini-cli"
      unzip -q "$src" -d "$out/lib/gemini-cli"
      makeWrapper ${pkgs.lib.getExe pkgs.nodejs} "$out/bin/gemini" \
        --add-flags "$out/lib/gemini-cli/gemini.js"
      runHook postInstall
    '';

    doInstallCheck = true;
    installCheckPhase = ''
      runHook preInstallCheck
      test "$(HOME=$(mktemp -d) "$out/bin/gemini" --version)" = "$version"
      runHook postInstallCheck
    '';
  };
in
{
  home.packages = [ gemini ];
}
