{
  description = "NixOS configuration by Ashton A.";

  inputs = {
    helium = {
      inputs = {
        home-manager.follows = "home-manager";
        nixpkgs.follows = "nixpkgs";
      };
      url = "github:0xc000022070/helium-browser-flake";
    };
    home-manager = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:nix-community/home-manager";
    };
    impermanence = {
      inputs.home-manager.follows = "home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:nix-community/impermanence";
    };
    llm-agents.url = "github:numtide/llm-agents.nix";
    # Not following our nixpkgs on purpose: its binary cache is built against its own pin.
    nix-amd-ai.url = "github:noamsto/nix-amd-ai";
    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
    nix-flatpak.url = "github:gmodena/nix-flatpak/latest";
    nix-index-database = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:nix-community/nix-index-database";
    };
    nixos-hardware = {
      inputs.nixpkgs.follows = "nixpkgs";
      url = "github:NixOS/nixos-hardware";
    };
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    wallpapers = {
      flake = false;
      url = "git+https://github.com/UHDbits/wallpapers.git?lfs=1";
    };
    z13helper.url = "github:UHDbits/z13helper";
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      lib = import ./lib { inherit (nixpkgs) lib; };
      specialArgs = {
        inherit inputs;
        inherit (lib) scanPaths;
      };
      system = "x86_64-linux";
      hosts = [
        "uhdflow"
        "uhdprobook"
      ];
    in
    {
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree;

      nixosConfigurations = nixpkgs.lib.genAttrs hosts (
        host:
        nixpkgs.lib.nixosSystem {
          inherit specialArgs system;
          modules = [
            ./modules/base
            ./hosts/${host}
          ];
        }
      );
    };
}
