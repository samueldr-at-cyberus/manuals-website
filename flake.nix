{
  description = "A flake to build the CTRL-OS Manual, based on the original sources";

  inputs = {
    flake-parts.url = "github:hercules-ci/flake-parts";
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.xz";
    ctrlos-2405.url = "https://channels.ctrl-os.com/channel/ctrlos-24.05.tar.xz";
    preCommitHooksNix = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      imports = [
        inputs.preCommitHooksNix.flakeModule
        ./checks
      ];

      perSystem =
        {
          pkgs,
          config,
          system,
          ...
        }:
        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
          };

          packages = rec {
            manualWebsite = pkgs.callPackage ./pkgs/combined-website {
              channels = [
                inputs.ctrlos-2405
              ];
              # Used to change the release information details.
              nixpkgsUnstableVersion = inputs.nixpkgs.lib.trivial.release;
            };
            manualWebsiteExtended = manualWebsite.override {
              channels = [
                inputs.ctrlos-2405
                inputs.nixpkgs
              ];
            };
          };

          formatter = pkgs.nixfmt-rfc-style;

          devShells.default = pkgs.mkShell {
            packages = [
              pkgs.nixfmt-rfc-style
            ]
            ++ config.pre-commit.settings.enabledPackages;
            shellHook = config.pre-commit.installationScript;
          };
        };
    };
}
