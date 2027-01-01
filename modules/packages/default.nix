{ pkgs, pkgs-unstable, lib, enableTerminal, ... }: {
  # Keep directory history local to each desktop and leave cd unchanged.
  programs.zoxide = lib.mkIf enableTerminal {
    enable = true;
    enableFishIntegration = true;
    enableBashIntegration = true;
  };

  home.packages = with pkgs; [
    # Core utilities
    coreutils
    curl
    xclip
    fastfetch

    # File tools
    tree
    file
    unzip
    zip

    # Search tools
    ripgrep
    fd
    fzf

    # File managers
    yazi
    bat

    # Process tools
    htop
    btop

    # Git tools
    git
    lazygit
    gh

    # Network tools
    jq
    yq
    kubectl
    kubeseal

    # Development tools
    gnumake
    cmake

    # dot dir
    direnv
    nix-direnv
    
    # secrets
    sops
    age

    # nix tools
    comma # https://github.com/nix-community/comma
  ] ++ lib.optionals enableTerminal [
    television
    navi
    dust
    duf

    # Data and logs
    jnv
    csvlens
    lnav
    ov

    # Network tools
    xh
    bandwhich

    # Git tools
    difftastic
    pkgs-unstable.git-surgeon

    hyperfine
    watchexec
    nix-output-monitor
    nvd
    nix-tree
  ];
}
