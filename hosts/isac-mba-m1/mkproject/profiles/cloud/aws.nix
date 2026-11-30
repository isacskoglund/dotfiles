{ pkgs, config, ... }:

{
  packages = [ pkgs.awscli2 ];

  # Keep this project's AWS config/credentials out of the shared ~/.aws, so
  # logins for different clients/jobs never mix.
  env.AWS_CONFIG_FILE = "${config.env.DEVENV_ROOT}/.devenv/aws/config";
  env.AWS_SHARED_CREDENTIALS_FILE = "${config.env.DEVENV_ROOT}/.devenv/aws/credentials";
}
