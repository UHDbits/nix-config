{ inputs, pkgs, ... }:
{
  imports = [ inputs.helium.nixosModules.default ];

  # Region selection for gpu-screen-recorder's `-w region`.
  environment.systemPackages = [ pkgs.slurp ];

  programs = {
    fish.enable = true;
    # Installs the package and capability wrapper so KMS capture works without root.
    gpu-screen-recorder.enable = true;
    # System policies (/etc/chromium/policies/managed/helium.json); the package
    # itself is wrapped and installed per-user via Home Manager.
    helium-browser = {
      enable = true;
      package = null;
      policies = {
        # Disable Energy Saver (it otherwise turns on whenever on battery).
        BatterySaverModeAvailability = 0;
        # Explicit Google URLs avoid ungoogled-chromium's {google:baseURL} stubbing.
        DefaultSearchProviderEnabled = true;
        DefaultSearchProviderKeyword = "google.com";
        DefaultSearchProviderName = "Google";
        DefaultSearchProviderSearchURL = "https://www.google.com/search?q={searchTerms}";
        DefaultSearchProviderSuggestURL = "https://www.google.com/complete/search?client=chrome&q={searchTerms}";
        # Skip the startup profile picker and open directly into the default profile.
        ProfilePickerOnStartupAvailability = 1;
        SearchSuggestEnabled = true;
      };
    };
    nh = {
      clean = {
        enable = true;
        extraArgs = "--keep-since 7d --keep 5";
      };
      enable = true;
    };
  };

  services.flatpak.enable = true;
}
