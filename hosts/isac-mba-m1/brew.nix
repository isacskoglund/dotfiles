{ ... }: {
  homebrew = {
    enable = true;

    brews = [
      "bitwarden-cli"
      "azure-cli"
    ];
    casks = [
      "alacritty"
      "google-chrome"
      "brave-browser"
      "font-jetbrains-mono-nerd-font"
      "karabiner-elements"
      "rectangle"
      "skim"
      "visual-studio-code"
      "cursor"
      "tunnelblick"
      "bitwarden"
      "mullvadvpn"
      "gcloud-cli"
    ];
  };
}