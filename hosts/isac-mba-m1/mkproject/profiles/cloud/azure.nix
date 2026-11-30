{ pkgs, config, ... }:

{
  packages = [ pkgs.azure-cli ];

  # Keep this project's az config/credentials/extensions out of the shared
  # ~/.azure, so logins for different clients/jobs never mix. az installs
  # extensions under $AZURE_CONFIG_DIR/cliextensions by default, so this
  # scopes those too.
  env.AZURE_CONFIG_DIR = "${config.env.DEVENV_ROOT}/.devenv/azure";
}
