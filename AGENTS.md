# Shell conventions

- On x1 and centre the desktop user logs into fish. Zellij follows the same choice. Server and standalone Home Manager targets retain their existing shells.
- For Bash syntax in automation, use an explicit Bash shebang or invoke `bash -c '…'`. Do not assume `$SHELL` is Bash. Interactive aliases are unavailable in scripts.
- Shared aliases live in `modules/bash/default.nix`. Fish imports them in `modules/fish.nix`. Check quoting and argument forwarding in both shells. Keep commands that change the parent shell (such as mkcd) native to each shell.
- Edit the shared Bash implementations of apply, extract and cocp under `modules/bash/scripts/`. Fish calls them through Nix-generated executables. Keep machine-specific overrides in ~/.config/fish/local.fish or ~/.config/bash/local.bash. Do not commit account data.
- Avoid `apply` for validation. It stages the working tree and activates a configuration. Use `nix build --no-link '.#nixosConfigurations."user@x1".config.system.build.toplevel'` for a build without switching. Test generated fish files with `fish -n` and use a disposable HOME for interactive tests.
