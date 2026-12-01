{ inputs, pkgs, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  # CLIs T3 Code finds on its PATH. cloudflared replaces the T3CODE_CLOUDFLARED_PATH
  # that nixpkgs' t3code wrapper set.
  t3code = llmAgents.t3code.override {
    providerPackages = [
      llmAgents.antigravity-cli
      llmAgents.claude-code
      llmAgents.codex
      pkgs.cloudflared
      pkgs.gh
      pkgs.git
    ];
  };
in
{
  imports = [
    inputs.codex-desktop-linux.homeManagerModules.default
    inputs.helium.homeModules.default
  ];

  home.packages = [
    inputs.claude-desktop-extra.packages.${pkgs.stdenv.hostPlatform.system}.default
    llmAgents.antigravity-cli
    pkgs.cine
    pkgs.gitte
    pkgs.loupe
    # programs.t3code installs only the server output; the desktop app is separate.
    t3code.desktop
  ];

  programs = {
    codexDesktopLinux.enable = true;
    ghostty = {
      enable = true;
      enableFishIntegration = true;
    };
    helium = {
      enable = true;
      flags = [ "--ozone-platform-hint=auto" ];
    };
    t3code = {
      enable = true;
      package = t3code;
    };
    thunderbird = {
      enable = true;
      profiles.default = {
        isDefault = true;
        settings = { };
      };
    };
    zed-editor.enable = true;
  };
}
