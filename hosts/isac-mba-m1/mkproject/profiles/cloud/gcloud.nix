{ pkgs, config, ... }:

{
  # Add extra components here as needed, e.g.
  # pkgs.google-cloud-sdk.components.gke-gcloud-auth-plugin
  packages = [
    (pkgs.google-cloud-sdk.withExtraComponents [ ])
  ];

  # Keep this project's gcloud config/credentials out of the shared
  # ~/.config/gcloud, so logins for different clients/jobs never mix.
  env.CLOUDSDK_CONFIG = "${config.env.DEVENV_ROOT}/.devenv/gcloud";
}
