{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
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

  # T3 Code theme colors and the Noctalia (Material 3) tokens they follow.
  t3CodeTokens = {
    canvas = "surface";
    chrome = "surface_container_lowest";
    toolbar = "surface_container_low";
    toolbarForeground = "on_surface";
    toolbarBorder = "outline_variant";
    toolbarControl = "surface_container";
    toolbarControlForeground = "on_surface";
    toolbarControlHover = "surface_container_high";
    surface = "surface_container";
    surfaceRaised = "surface_container_high";
    surfaceOverlay = "surface_container_highest";
    text = "on_surface";
    textMuted = "on_surface_variant";
    border = "outline_variant";
    input = "surface_container_high";
    focus = "primary";
    accent = "primary";
    accentForeground = "on_primary";
    secondary = "surface_container_high";
    secondaryForeground = "on_surface";
    muted = "surface_container";
    mutedForeground = "on_surface_variant";
    placeholder = "outline";
    secondaryLabel = "on_surface_variant";
    iconMuted = "outline";
    error = "error";
    errorForeground = "on_error_container";
    errorSurface = "error_container";
    warning = "tertiary";
    warningForeground = "on_tertiary_container";
    warningSurface = "tertiary_container";
    update = "secondary";
    updateForeground = "on_secondary_container";
    updateSurface = "secondary_container";
    accentSurface = "primary_container";
    accentSurfaceForeground = "on_primary_container";
    messageSurface = "surface_container";
    messageForeground = "on_surface";
    messageAction = "surface_container_high";
    messageActionForeground = "on_surface";
    messageActionHover = "surface_container_highest";
    codeBackground = "surface_container_lowest";
    codeForeground = "on_surface";
    searchMatchBackground = "secondary_container";
    searchMatchForeground = "on_secondary_container";
    searchMatchActiveBackground = "primary";
    searchMatchActiveForeground = "on_primary";
    sidebar = "surface_container_lowest";
    sidebarForeground = "on_surface";
    sidebarMutedForeground = "on_surface_variant";
    sidebarControlSurface = "surface_container_low";
    sidebarRowHover = "surface_container";
    sidebarRowActive = "surface_container_high";
    sidebarRowSelected = "surface_container_high";
    sidebarBorder = "outline_variant";
    terminalBackground = "terminal_background";
    terminalForeground = "terminal_foreground";
    terminalCursor = "terminal_cursor";
    terminalSelection = "terminal_selection_bg";
    terminalScrollbar = "outline_variant";
    terminalScrollbarHover = "outline";
  };
  t3CodeColors = mode: lib.mapAttrs (_: token: "{{ colors.${token}.${mode}.hex }}") t3CodeTokens;

  t3CodeNoctaliaTemplate = pkgs.writeText "t3-code-noctalia.json" (
    builtins.toJSON {
      version = 1;
      name = "Noctalia";
      appearance = "{{ mode }}";
      canvas = "{{ colors.surface.default.hex }}";
      accent = "{{ colors.primary.default.hex }}";
      colors = t3CodeColors "default";
      variants = {
        dark = t3CodeColors "dark";
        light = t3CodeColors "light";
      };
    }
  );
in
{
  # Global agent instructions, shared by Claude Code, Codex, and Antigravity.
  home.file = lib.genAttrs [
    ".claude/CLAUDE.md"
    ".codex/AGENTS.md"
    ".gemini/AGENTS.md"
  ] (_: { source = ../../assets/AGENTS.md; });

  home.packages = [
    llmAgents.antigravity-cli
    # programs.t3code installs only the server output; the desktop app is separate.
    t3code.desktop
  ];

  programs = {
    claude-code = {
      enable = true;
      package = llmAgents.claude-code;
    };
    noctalia.settings.theme.templates.user.t3-code = {
      input_path = "${t3CodeNoctaliaTemplate}";
      output_path = "${config.home.homeDirectory}/.t3/userdata/themes/noctalia.json";
      post_hook = "${t3code}/bin/t3 theme set noctalia";
    };
    t3code = {
      enable = true;
      package = t3code;
    };
  };
}
