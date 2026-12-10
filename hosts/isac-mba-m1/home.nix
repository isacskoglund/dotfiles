{ inputs, config, pkgs, lib, ... }:

{
  # Home Manager needs a bit of information about you and the paths it should
  # manage.
  home.username = "isacskoglund";
  home.homeDirectory = "/Users/isacskoglund";

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "24.05"; # Please read the comment before changing.

  # The home.packages option allows you to install Nix packages into your
  # environment.
  home.packages = with pkgs; [
    pure-prompt
    gh
    jq
    lf
    colima
    docker
    docker-compose
    devenv
    google-cloud-sql-proxy # `cloud-sql-proxy` — IAM-authed tunnel to Cloud SQL (gcloud cask provides gcloud itself)
    typst # Typesetting engine for the monthly report PDF (scripts/monthly-report/assemble.ts)
    (pkgs.callPackage ./mkproject { }) # `mkproject` — scaffold a new devenv-based project
    # # Adds the 'hello' command to your environment. It prints a friendly
    # # "Hello, world!" when run.
    # pkgs.hello

    # # It is sometimes useful to fine-tune packages, for example, by applying
    # # overrides. You can do that directly here, just don't forget the
    # # parentheses. Maybe you want to install Nerd Fonts with a limited number of
    # # fonts?
    # (pkgs.nerdfonts.override { fonts = [ "FantasqueSansMono" ]; })

    # # You can also create simple shell scripts directly inside your
    # # configuration. For example, this adds a command 'my-hello' to your
    # # environment:
    # (pkgs.writeShellScriptBin "my-hello" ''
    #   echo "Hello, ${config.home.username}!"
    # '')
  ];

  # Home Manager is pretty good at managing dotfiles. The primary way to manage
  # plain files is through 'home.file'.
  home.file = {
    # # Building this configuration will create a copy of 'dotfiles/screenrc' in
    # # the Nix store. Activating the configuration will then make '~/.screenrc' a
    # # symlink to the Nix store copy.
    # ".screenrc".source = dotfiles/screenrc;

    # # You can also set the file content immediately.
    # ".gradle/gradle.properties".text = ''
    #   org.gradle.console=verbose
    #   org.gradle.daemon.idletimeout=3600000
    # '';

    ".fzf".source = ./.fzf;
    ".config/nvim".source = ./nvim;
    ".config/alacritty".source = ./alacritty;
    ".config/colima/default/colima.yaml".source = ./colima/default/colima.yaml;
    ".config/docker/config.json".source = ./docker/config.json;
  };

  # Karabiner-Elements (17+) refuses to run with a read-only karabiner.json, so
  # copy it in as a writable file instead of symlinking into the Nix store.
  # The repo version still wins: it's re-copied on every switch.
  home.activation.karabinerConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    dir="$HOME/.config/karabiner"
    if [ -L "$dir" ]; then run rm "$dir"; fi
    run mkdir -p "$dir"
    run install -m 644 ${./karabiner/karabiner.json} "$dir/karabiner.json"
  '';

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. These will be explicitly sourced when using a
  # shell provided by Home Manager. If you don't want to manage your shell
  # through Home Manager then you have to manually source 'hm-session-vars.sh'
  # located at either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/isacskoglund/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    EDITOR = "nvim";
    SSH_AUTH_SOCK = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";
    COLIMA_HOME = "${config.home.homeDirectory}/.config/colima";
    COLIMA_SAVE_CONFIG=0;
    DOCKER_CONFIG = "${config.home.homeDirectory}/.config/docker";
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Isac Skoglund";
        email = "isacskoglund02@gmail.com";
      };
      credential = {
        # Allow git to use the credentials from gh cli when pushing to github
        helper = "!gh auth git-credential";
      };
      alias = {
        st = "status";
        co = "checkout";
        br = "branch";
        cm = "commit -m";
        df = "diff";
        lg = "log --oneline --graph --decorate";
        lga = "log --oneline --graph --decorate --all";
        lga1 = "log --oneline --graph --decorate --all -n 1";
        lga2 = "log --oneline --graph --decorate --all -n 2";
      };
    };
  };

  # Setup zsh
  programs.zsh = {
    enable = true;
    history = {
      save = 10000;
      size = 10000;
      path = "${config.home.homeDirectory}/.cache/zsh/history";
      share = true;
      ignoreSpace = true;
    };
    syntaxHighlighting.enable = true;
    autosuggestion.enable = true;
    shellAliases = {
      tf = "terraform";
      t = "tmux";
      ta = "tmux new-session -A -s default";
      # TODO: Avoid hardcoding the path to the flake, use a variable in ~/.zshenv or similar
      switch = "sudo darwin-rebuild switch --flake ~/Repos/dotfiles#isac-mba-m1";
    };
    initContent = builtins.readFile ./.zshrc.extra.sh;
  };

  # Configure fzf
  programs.fzf = {
    enable = true;
  };

  programs.neovim = {
    enable = true;

    viAlias = true;
    vimAlias = true;
    vimdiffAlias = true;
    withRuby = true;
    withPython3 = true;

    extraPackages = with pkgs; [
      gopls
      rust-analyzer
      typescript-language-server
      pyright
      lua-language-server
      nil
      ripgrep
      fzf
    ];

    plugins = with pkgs.vimPlugins; [
      nvim-lspconfig
      telescope-nvim
      catppuccin-nvim
      lualine-nvim
      nvim-treesitter.withAllGrammars
      gitsigns-nvim
      nvim-tree-lua
      nvim-web-devicons
      nvim-lspconfig
      nvim-cmp
      cmp-path
      cmp-nvim-lsp
      vim-tmux-navigator
      neogit
    ];
  };

  programs.tmux = {
    enable = true;

    plugins = with pkgs.tmuxPlugins; [
      sensible
      yank
      vim-tmux-navigator 
      catppuccin
    ];

    extraConfig = (builtins.readFile ./tmux/tmux.conf) + "set -g default-command ${pkgs.zsh}/bin/zsh\n";
  };

  programs.direnv = {
    enable = true;
    enableBashIntegration = true; # see note on other shells below
    nix-direnv.enable = true;
  };
}
