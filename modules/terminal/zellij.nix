{ config, ... }: {
  programs.zellij = {
    enable = true;
    settings = {
      default_shell = config.home.sessionVariables.SHELL;
    };
  };
}
