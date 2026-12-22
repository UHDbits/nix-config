{ scanPaths, ... }:
{
  imports = scanPaths ./programs;

  home.stateVersion = "26.11";
}
