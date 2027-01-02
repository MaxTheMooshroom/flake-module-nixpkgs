{
  description = "A flake-parts module for customizing nixpkgs";

  inputs =
    {
      flake-parts.url = "github:hercules-ci/flake-parts";

      mlib.url = "github:MaxTheMooshroom/mlib.nix";
      mlib.inputs.flake-parts.follows = "flake-parts";
    }
    ;

  outputs =
    inputs:
    inputs.mlib.lib.mkFlake
      { inherit inputs; }
      (
        { mlib, lib, ... }:
        let
          nixpkgs-module =
            (import ./.nix/modules/flake-parts/nixpkgs)
              { inherit mlib; }
            ;
        in
          {
            systems = lib.systems.flakeExposed;

            imports =
              with inputs.flake-parts.flakeModules;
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
                        nixpkgs.overlays =
                          [
                            (_: { _type = "pkgs"; })
                            (_: _: { _type = "pkgs"; })
                          ]
                          ;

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
