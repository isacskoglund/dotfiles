{ pkgs, ... }:

let
  profilesDir = ./profiles;
in
pkgs.writeShellApplication {
  name = "mkproject";
  runtimeInputs = [ pkgs.git pkgs.gh pkgs.fzf pkgs.devenv ];
  text = ''
    PROFILES_DIR="${profilesDir}"
    ${builtins.readFile ./mkproject.sh}
  '';
}
