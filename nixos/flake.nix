# nixos/flake.nix
{

  description = "Sy's nixos system flake";

  # to resolve noctalia cache issues, recommended by noctalia on nix
  nixConfig = {
    extra-substituters = [ "https://noctalia.cachix.org" ];
    extra-trusted-public-keys = [ "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=" ];
  };

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    # or
    # nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      # url = "github:noctalia-dev/noctalia";
      # pin to this branch which always points to the latest cached commit
      url = "github:noctalia-dev/noctalia/cachix";
      # inputs.nixpkgs.follows = "nixpkgs";
    };

    helium-flake = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    oniri-src = {
      # https://github.com/NixOS/nix/blob/1ed54a0fd62da96d4f5e9c806555861e46f65341/src/nix/flake.md?plain=1#L315
      url = "github:Antiz96/oniri/v1.3.5";
      flake = false; # treat this as source code instead of a flake
    };

    yapfast.url = "github:yapfast/yapfast";
  };


  outputs =  {self, nixpkgs, nixpkgs-unstable, home-manager, zen-browser, noctalia, helium-flake, oniri-src, yapfast, ... } @ inputs :
    let
      lib = nixpkgs.lib;
      system = "x86_64-linux";
      # this version cannot be congfigured?
      # pkgs = nixpkgs.legacyPackages.${system};
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [
          helium-flake.overlays.default
        ];
      };

      oniri = pkgs.rustPlatform.buildRustPackage {
        # documentation
        pname = "oniri";
        version = "1.3.5";

        src = oniri-src;

        cargoLock.lockFile = "${oniri-src}/Cargo.lock";

        nativeBuildInputs = with pkgs; [
          pkg-config
        ];

        meta = {
          description = "Niri support to dynamically maximize lone windows on a workspace.";
          homepage = "https://github.com/Antiz96/oniri";
          license = pkgs.lib.licenses.gpl3Plus;
        };
      };

      upkgs = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };

      # Generate NixOS configurations for all hosts
    mkHosts = {
      hostsDir ? ./hosts,
    }:

    let
      # Automatically discover host directories
      hosts = builtins.readDir hostsDir;

      hostNames = builtins.filter
        (name: hosts.${name} == "directory")
        (builtins.attrNames hosts);

      # Shared NixOS modules
      sharedModules = [
        ./configuration.nix
        ./mods
        home-manager.nixosModules.home-manager

        {
          audio.enable = true;
          keyb.enable = true;
          thunar.enable = true;
          style.enable = true;

          environment.systemPackages = with pkgs; [
            helium
          ];

          home-manager = {
            backupFileExtension = "bak";
            useGlobalPkgs = true;
            useUserPackages = true;

            extraSpecialArgs = {
              inherit upkgs inputs zen-browser noctalia oniri;
              yapfast = yapfast.packages.${system}.yapfast;
            };

            users.unsyned = {
              imports = [ ./home.nix ];

              home.stateVersion = "26.05"; # move to host/config.nix if versions diverge {home-manager.users.unsyned.home.stateVersion = "26.05";}
              home.username = "unsyned";
              home.homeDirectory = "/home/unsyned";
            };
          };
        }
      ];

      # Generate each host configuration automatically
      mkHost = hostname: lib.nixosSystem {
        inherit system pkgs;

        specialArgs = {
          inherit noctalia oniri inputs;
        };

        modules = sharedModules ++ [
          (hostsDir + "/${hostname}/configuration.nix")
          (hostsDir + "/${hostname}/hardware-configuration.nix")
        ];
      };

    in
    lib.genAttrs hostNames mkHost;

      in {
        packages = {
          ${system} = {
            oniri = oniri;
            default = oniri;
          };
        };

        nixosConfigurations = mkHosts {};
      };
}
