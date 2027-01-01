{ pkgs, ... }:
let
  herdr = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "herdr-app";
    version = "0.1.21";
    src = pkgs.fetchurl {
      url = "https://releases.herdr.dev/app/${version}/herdr-app-linux-x86_64.tar.gz";
      sha256 = "bcd5055b2309268cdd9e7fa4b6ddfa3e3abc5c6ffb133dcbe61cea44a4a51d35";
    };
    core = pkgs.fetchurl {
      url = "https://releases.herdr.dev/core/0.1.23/herdr-core-linux-x86_64.tar.gz";
      sha256 = "c2779a183d8dae5183e08a3492b7fcb24e95d5da26386428365a884a9c02066d";
    };

    nativeBuildInputs = with pkgs; [ autoPatchelfHook makeWrapper copyDesktopItems ];
    buildInputs = with pkgs; [ libxcb libxkbcommon stdenv.cc.cc.lib ];
    runtimeDependencies = with pkgs; [ vulkan-loader wayland libglvnd ];

    installPhase = ''
      runHook preInstall
      install -Dm755 herdr-app "$out/bin/herdr-app"
      install -Dm644 herdr-app.svg "$out/share/icons/hicolor/scalable/apps/herdr-app.svg"
      install -Dm644 -t "$out/share/doc/herdr-app" LICENSE THIRD-PARTY-NOTICES
      mkdir core
      tar -xzf "$core" -C core
      install -Dm755 core/herdr-core "$out/bin/herdr-core"
      install -Dm644 -t "$out/share/doc/herdr-core" core/LICENSE core/THIRD-PARTY-NOTICES
      wrapProgram "$out/bin/herdr-app" --prefix PATH : "$out/bin"
      runHook postInstall
    '';

    desktopItems = [
      (pkgs.makeDesktopItem {
        name = "herdr-app";
        desktopName = "Herdr";
        exec = "herdr-app";
        icon = "herdr-app";
        startupWMClass = "herdr-app";
        categories = [ "Development" "TerminalEmulator" ];
      })
    ];
    meta.platforms = [ "x86_64-linux" ];
  };
in {
  home.packages = [ herdr (pkgs.callPackage ./herdr-launcher.nix { inherit herdr; }) ];
}
