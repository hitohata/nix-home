{ pkgs, ... }: {
  i18n = {
    defaultLocale = "en_CA.UTF-8";
    inputMethod = {
      enable = true;
      type = "ibus";
      ibus = {
        engines = [
          (pkgs.ibus-engines.mozc.overrideAttrs (old: {
            # Backport google/mozc#1059 and #1567 for Super+Space on Wayland.
            postPatch = (old.postPatch or "") + ''
              substituteInPlace src/unix/ibus/key_event_handler.cc \
                --replace-fail '  key->Clear();' '  key->Clear();
                constexpr uint kDesktopModifiers =
                    IBUS_MOD3_MASK | IBUS_MOD4_MASK | IBUS_MOD5_MASK |
                    IBUS_SUPER_MASK | IBUS_HYPER_MASK | IBUS_META_MASK;
                if (modifiers & kDesktopModifiers) {
                  return false;
                }'
            '';
          }))
        ];
        # Plasma Wayland starts IBus through KWin's virtual-keyboard bridge.
        # Do not load the legacy Qt/GTK IBus modules in that session: they
        # bypass the bridge and leave Mozc in direct (Latin) input mode.
        waylandFrontend = true;
      };
    };
  };

  fonts.packages = with pkgs; [
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
  ];
}
