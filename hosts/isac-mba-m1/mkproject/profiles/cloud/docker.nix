{ config, ... }:

{
  # Keep this project's docker config (auths, credHelpers, cli-plugins) out
  # of the shared ~/.config/docker, so logins for different clients/jobs
  # never mix. `docker buildx install` / cli-plugin lookups already respect
  # $DOCKER_CONFIG/cli-plugins, so this scopes those too.
  env.DOCKER_CONFIG = "${config.env.DEVENV_ROOT}/.devenv/docker";
}
