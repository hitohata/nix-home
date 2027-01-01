{ config, pkgs, lib, enableTerminal, ... }:
let
  # Run the existing Bash functions without re-parsing user arguments.
  bashFunction = name: source:
    let
      script = pkgs.writeShellScript name ''
        ${builtins.readFile source}
        ${name} "$@"
      '';
    in "${script} $argv";
  background = pkgs.writeShellScript "terminal-background"
    (builtins.readFile ./bash/scripts/terminal-background.sh);
in
{
  programs.fish = lib.mkIf enableTerminal {
    enable = true;
    shellAliases = config.programs.bash.shellAliases;
    functions = {
      mkcd = ''mkdir -p -- "$argv[1]"; and cd -- "$argv[1]"'';
      apply = bashFunction "apply" ./bash/scripts/apply.sh;
      extract = bashFunction "extract" ./bash/scripts/functions.sh;
      cocp = bashFunction "cocp" ./bash/scripts/functions.sh;
    };

    interactiveShellInit = ''
      set -gx EDITOR nvim
      set -gx VISUAL nvim
      if test -d "$HOME/.local/bin"
        fish_add_path --path "$HOME/.local/bin"
      end
      if test -x "$HOME/.codex/account-profiles/codex"
        function codex
          "$HOME/.codex/account-profiles/codex" $argv
        end
      end
      if test -r "$HOME/.config/fish/local.fish"
        source "$HOME/.config/fish/local.fish"
      end
      ${background}
    '';
  };
}
