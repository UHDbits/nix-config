{ config, scanPaths, ... }:
{
  imports = scanPaths ./programs;

  home.stateVersion = "26.11";

  xdg.userDirs = {
    createDirectories = true;
    enable = true;
    projects = "${config.home.homeDirectory}/Repositories";
  };
}
