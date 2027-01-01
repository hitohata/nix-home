{ stdenvNoCC, python3, gtk4, gobject-introspection, wrapGAppsHook4,
  copyDesktopItems, makeDesktopItem, git, herdr, lib }:
let
  python = python3.withPackages (p: [ p.pygobject3 ]);
in stdenvNoCC.mkDerivation {
  pname = "herdr-launcher";
  version = "1";
  dontUnpack = true;
  nativeBuildInputs = [ gobject-introspection wrapGAppsHook4 copyDesktopItems ];
  buildInputs = [ gtk4 python ];
  installPhase = ''
    runHook preInstall
    install -Dm755 ${./herdr-launcher.py} "$out/bin/herdr-launcher"
    patchShebangs "$out/bin"
    runHook postInstall
  '';
  preFixup = ''
    gappsWrapperArgs+=(--prefix PATH : ${lib.makeBinPath [ herdr git ]})
  '';
  desktopItems = [
    (makeDesktopItem {
      name = "herdr-launcher";
      desktopName = "Herdr Projects";
      exec = "herdr-launcher";
      icon = "herdr-app";
      categories = [ "Development" ];
      keywords = [ "Codex" "Git" "Worktree" ];
    })
  ];
}
