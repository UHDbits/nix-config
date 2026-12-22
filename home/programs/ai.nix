{
  config,
  inputs,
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

  # Noctalia Material 3 template for T3 Code (~/.t3/userdata/themes/noctalia.json).
  t3CodeColors =
    mode:
    let
      c = token: "{{ colors.${token}.${mode}.hex }}";
    in
    {
      canvas = c "surface";
      chrome = c "surface_container_lowest";
      toolbar = c "surface_container_low";
      toolbarForeground = c "on_surface";
      toolbarBorder = c "outline_variant";
      toolbarControl = c "surface_container";
      toolbarControlForeground = c "on_surface";
      toolbarControlHover = c "surface_container_high";
      surface = c "surface_container";
      surfaceRaised = c "surface_container_high";
      surfaceOverlay = c "surface_container_highest";
      text = c "on_surface";
      textMuted = c "on_surface_variant";
      border = c "outline_variant";
      input = c "surface_container_high";
      focus = c "primary";
      accent = c "primary";
      accentForeground = c "on_primary";
      secondary = c "surface_container_high";
      secondaryForeground = c "on_surface";
      muted = c "surface_container";
      mutedForeground = c "on_surface_variant";
      placeholder = c "outline";
      secondaryLabel = c "on_surface_variant";
      iconMuted = c "outline";
      error = c "error";
      errorForeground = c "on_error_container";
      errorSurface = c "error_container";
      warning = c "tertiary";
      warningForeground = c "on_tertiary_container";
      warningSurface = c "tertiary_container";
      update = c "secondary";
      updateForeground = c "on_secondary_container";
      updateSurface = c "secondary_container";
      accentSurface = c "primary_container";
      accentSurfaceForeground = c "on_primary_container";
      messageSurface = c "surface_container";
      messageForeground = c "on_surface";
      messageAction = c "surface_container_high";
      messageActionForeground = c "on_surface";
      messageActionHover = c "surface_container_highest";
      codeBackground = c "surface_container_lowest";
      codeForeground = c "on_surface";
      searchMatchBackground = c "secondary_container";
      searchMatchForeground = c "on_secondary_container";
      searchMatchActiveBackground = c "primary";
      searchMatchActiveForeground = c "on_primary";
      sidebar = c "surface_container_lowest";
      sidebarForeground = c "on_surface";
      sidebarMutedForeground = c "on_surface_variant";
      sidebarControlSurface = c "surface_container_low";
      sidebarRowHover = c "surface_container";
      sidebarRowActive = c "surface_container_high";
      sidebarRowSelected = c "surface_container_high";
      sidebarBorder = c "outline_variant";
      terminalBackground = c "terminal_background";
      terminalForeground = c "terminal_foreground";
      terminalCursor = c "terminal_cursor";
      terminalSelection = c "terminal_selection_bg";
      terminalScrollbar = c "outline_variant";
      terminalScrollbarHover = c "outline";
    };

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
