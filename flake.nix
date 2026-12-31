{
  description = "Umbriel and Noctalia desktop, Home Manager and Whiteout workstation";
  inputs = {
    machine = {
      url = "path:./hosts/whiteout/example";
      flake = false;
    };
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    catppuccin = {
      url = "github:catppuccin/nix/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Match the port used by the 26.05 module and keep it readable offline.
    catppuccin-limine = {
      url = "github:catppuccin/limine/01c564b7903280d12950acd19237774d07ad163c";
      flake = false;
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";
      username = "eugene";
      specialArgs = { inherit inputs username; };
      hasMachine = builtins.pathExists (inputs.machine + "/layout.json")
        && builtins.pathExists (inputs.machine + "/printer.json");
      desktop = import ./modules/profile.nix { inherit inputs; };
      workstation = nixpkgs.lib.nixosSystem {
        inherit system specialArgs;
        modules = [
          home-manager.nixosModules.home-manager
          inputs.catppuccin.nixosModules.catppuccin
          ./modules/system.nix
          ./hosts/whiteout/hardware.nix
          ./modules/gaming.nix
          ./hosts/whiteout/storage.nix
          ./modules/desktop.nix
          ./modules/packages.nix
          ./modules/media.nix
          ./modules/compat.nix
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = specialArgs;
              users.${username} = {
                imports = [
                  (import ./home/desktop.nix { })
                  ./home/personal.nix
                  ./home/media.nix
                  ./home/jarvis.nix
                ];
                home = {
                  inherit username;
                  homeDirectory = "/home/${username}";
                  stateVersion = "26.11";
                };
                programs.home-manager.enable = true;
              };
            };
          }
        ];
      };
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      nixosModules = {
        inherit desktop;
        default = desktop;
      };
      nixosConfigurations = nixpkgs.lib.optionalAttrs hasMachine {
        whiteout = workstation;
        Whiteout = workstation;
      };
      packages.${system} = {
        gaussian = pkgs.callPackage ./packages/gaussian.nix { };
        zen = import ./packages/zen.nix {
          inherit pkgs;
          inherit (inputs) zen-browser;
        };
      } // nixpkgs.lib.optionalAttrs hasMachine {
        system = workstation.config.system.build.toplevel;
      };
      checks.${system}.desktop = pkgs.runCommand "desktop-activation-tests" {
        nativeBuildInputs = [ pkgs.python3 pkgs.bash ];
      } ''
        cd ${self.outPath}
        python3 -B -m unittest discover -s tests -v
        touch "$out"
      '';
      formatter.${system} = pkgs.nixfmt;
    };
}
