{ pkgs }:
let
  python = pkgs.python3.withPackages (ps: [ ps.pygobject3 ]);
  libs = with pkgs; [
    icu openssl zlib fontconfig freetype libX11 libICE libSM libXrandr
    libXcursor libXi libXext libXrender libXfixes vulkan-loader
  ];
in
pkgs.stdenv.mkDerivation rec {
  pname = "ibus-meltype";
  version = "2.0.0";
  src = pkgs.fetchurl {
    url = "https://github.com/meltype/Meltype/releases/download/v${version}/Meltype-${version}-linux.zip";
    hash = "sha256-L1sbqrrG1WdUisRpyo/9OC4CgvwFwb6uMRIEyxgViCs=";
  };
  nativeBuildInputs = with pkgs; [ unzip autoPatchelfHook makeWrapper ];
  buildInputs = libs ++ [ pkgs.stdenv.cc.cc.lib ];
  installPhase = ''
    dir=$out/lib/meltype
    mkdir -p "$dir" "$out/share/ibus/component" "$out/share/applications"
    cp -r *.so *.dic *.png zenzai meltype-settings ibus-engine-meltype LICENSE *.txt *.md "$dir/"
    chmod +x "$dir"/{ibus-engine-meltype,meltype-settings,zenzai/llama-server}
    substituteInPlace "$dir/ibus-engine-meltype" \
      --replace-fail '/usr/bin/env python3' '${python}/bin/python3'
    substitute meltype.xml "$out/share/ibus/component/meltype.xml" --replace-fail '@DIR@' "$dir"
    substitute ibus-setup-meltype.desktop "$out/share/applications/ibus-setup-meltype.desktop" \
      --replace-fail '@DIR@' "$dir"
    for prog in ibus-engine-meltype meltype-settings; do
      wrapProgram "$dir/$prog" \
        --prefix GI_TYPELIB_PATH : "${pkgs.ibus}/lib/girepository-1.0" \
        --prefix LD_LIBRARY_PATH : "$dir:${pkgs.lib.makeLibraryPath libs}"
    done
  '';
  dontStrip = true;
  meta.isIbusEngine = true;
  meta.platforms = [ "x86_64-linux" ];
}
