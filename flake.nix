{
  description = "Yuri's Flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Services
    scrob.url = "git+https://codeberg.org/bandithedoge/scrob.git";
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Term
    nekofetch.url = "github:2kool4idkwhat/nekofetch";
    nyaa = {
      url = "github:Beastwick18/nyaa";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    steam-tui = {
      url = "github:dmadisetti/steam-tui";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:nix-community/nixvim";
    };
    discordo-src = {
      url = "github:ayn2op/discordo";
      flake = false;
    };

    # Software
    clip-studio-paint = {
      url = "github:h-banii/clip-studio-paint-nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nixpkgs-stable.follows = "nixpkgs-stable";
    };
    millennium.url = "github:SteamClientHomebrew/Millennium?dir=packages/nix";
    nix-vscode-extensions.url = "github:nix-community/nix-vscode-extensions";
    artcraft = {
      url = "github:devitek/artcraft-nixos";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hytale-launcher.url = "github:JPyke3/hytale-launcher-nix";
    sable = {
      url = "git+https://git.sable.moe/SableClient/sable-next?ref=refs/tags/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # System
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    umbriel.url = "github:noctalia-dev/umbriel";
    noctalia-plugins = {
      url = "github:noctalia-dev/official-plugins";
      flake = false;
    };
    noctalia-community-plugins = {
      url = "github:noctalia-dev/community-plugins";
      flake = false;
    };
  };

  outputs = inputs @ { self, nixpkgs, home-manager, agenix, ... }: {
    nixosConfigurations.oppai = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      specialArgs = { inherit inputs self; };
      modules = [
        ./configuration.nix
        home-manager.nixosModules.home-manager
        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            extraSpecialArgs = { inherit inputs; };
            users.yuri = import ./home.nix;
            backupFileExtension = "backup";
            sharedModules = [
              agenix.homeManagerModules.default
            ];
          };
        }
      ];
    };
  };
}
