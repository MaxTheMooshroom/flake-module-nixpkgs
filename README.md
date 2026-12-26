
# A Nixpkgs FlakeModule

A flake-parts module for customizing nixpkgs.

## Quickstart

These modules pull heavily from the NixOS module source for
the nixpkgs modules, so if you're familiar there, this shouldn't
be too much of a stretch.

```nix
{
  inputs =
    {
      nixpkgs.url = "github:NixOS/nixpkgs/26.11";

      flake-parts.url = "github:hercules-ci/flake-parts";
      flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

      nixpkgs-module.url = "github:MaxTheMooshroom/flake-module-nixpkgs";
      nixpkgs-module.inputs.flake-parts.follows = "flake-parts";
    }
    ;

  outputs =
    { flake-parts, nixpkgs-module, ... }@inputs:
    flake-parts.lib.mkFlake
      { inherit inputs; }
      (
        { lib, ... }:
        {
          systems = lib.systems.flakeExposed;

          imports = [ nixpkgs-module.flakeModule ];

          perSystem =
            { self', pkgs, ... }:
            {
              # anything you'd pass to `import <nixpkgs> { /* ... */ }`
              # can be provided here in `perSystem.nixpkgs`.
              # by default, the `system` argument is pulled from
              # `perSystem`'s `system` module argument, so there's
              # no reason to provide it, but you can, as needed.
              # Unlike the NixOS nixpkgs modules, instead of using
              # `buildSystem` and `hostSystem`, you use `localSystem`
              # and `crossSystem` (respectively).
              #
              # If you are not cross-compiling, you should NOT set
              # `nixpkgs.crossSystem` as anything other than `null`,
              # prefering to leave it unset instead of `null`.
              nixpkgs =
                {
                  config =
                    {
                      allowUnfree = true;
                      # ...
                    }
                    ;
                }
                ;

              packages =
                {
                  default = self'.packages.my-package;
                  my-package =
                    pkgs.stdenv.mkDerivation
                      (
                        finalAttrs:
                        {
                          name = "my-package";
                          /* ... */
                        }
                      )
                    ;
                }
                ;
            }
            ;
        }
      )
      ;
}
```

