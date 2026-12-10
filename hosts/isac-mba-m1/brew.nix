{ ... }: {
  homebrew = {
    enable = true;

    # Uninstall (and remove app data of) anything not declared below on every switch.
    onActivation.cleanup = "zap";

    brews = [
      "bitwarden-cli"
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
      "tunnelblick"
      "bitwarden"
      "mullvad-vpn"
      "gcloud-cli"
      "libreoffice"
    ];
  };
}