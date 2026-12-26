{
  description = "A flake-parts module for customizing nixpkgs";

  inputs.flake-parts.url = "github:hercules-ci/flake-parts";

  outputs =
    { flake-parts, ... }@inputs:
    flake-parts.lib.mkFlake
      { inherit inputs; }
      (
        { lib, config, ... }:
        let nixpkgs-module = ./.nix/modules/flake-parts/nixpkgs; in
        {
          systems = lib.systems.flakeExposed;

          imports =
            with flake-parts.flakeModules;
            [
              flakeModules
              partitions
            ]
            ;

          flake.flakeModules =
            {
              default = nixpkgs-module;
              nixpkgs = nixpkgs-module;
            }
            ;

          partitionedAttrs.checks = "dev";
          partitions.dev =
            {
              extraInputsFlake = ./dev;
              module =
                {
                  imports = [ nixpkgs-module ];
                  perSystem =
                    { pkgs, ... }:
                    {
                      nixpkgs.config = {};
                      checks =
                        {
                          validate-pkgs = pkgs.emptyFile;
                        }
                        ;
                    }
                    ;
                }
                ;
            }
            ;
        }
      )
      ;
}
