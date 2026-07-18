{
  description = "MCP server for fragpipe smoke-test and fix-loop orchestration";

  inputs = {
    rs-harbor.url = "git+https://codeberg.org/caniko/rs-harbor.git?ref=trunk&rev=9bfa8bdb0ecb22d7bc11448665f7fbaebae7a759";

    nixpkgs.follows = "rs-harbor/nixpkgs";
    rust-overlay.follows = "rs-harbor/rust-overlay";
    crane.follows = "rs-harbor/crane";
    flake-utils.url = "github:numtide/flake-utils";

    fragpipe = {
      url = "git+ssh://git@codeberg.org/caniko/fragpipe.git";
      inputs.rs-harbor.follows = "rs-harbor";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.rust-overlay.follows = "rust-overlay";
      inputs.crane.follows = "crane";
      inputs.flake-utils.follows = "flake-utils";
    };
  };

  outputs = {
    self,
    nixpkgs,
    rs-harbor,
    rust-overlay,
    flake-utils,
    fragpipe,
    ...
  }:
    flake-utils.lib.eachDefaultSystem (system: let
      pkgs = import nixpkgs {
        inherit system;
        overlays = [(import rust-overlay)];
      };
      toolchain = rs-harbor.lib.mkToolchain {inherit pkgs;};
      craneLib = toolchain.craneLib;
      src = craneLib.cleanCargoSource ./.;
      commonArgs = {
        inherit src;
        strictDeps = true;
      };
      cargoArtifacts = craneLib.buildDepsOnly commonArgs;
      buildCache = rs-harbor.lib.mkBuildCachePolicy {
        inherit pkgs;
        buildPackageSet = pkgs.buildPackages;
        sccachePackage = pkgs.buildPackages.sccache;
        cacheRoot = null;
        namespaceScope = "canix-rust";
        namespaceGeneration = 5;
      };
      rawPackage = buildCache.withRustCache {
        package = craneLib.buildPackage (commonArgs
          // {
            inherit cargoArtifacts;
          });
      };
      package = pkgs.writeShellApplication {
        name = "fragpipe-mcp";
        runtimeInputs = [fragpipe.packages.${system}.default];
        text = ''
          exec ${rawPackage}/bin/fragpipe-mcp "$@"
        '';
      };
    in {
      packages = {
        default = package;
        fragpipe-mcp = package;
        raw = rawPackage;
      };

      apps.default = {
        type = "app";
        program = "${package}/bin/fragpipe-mcp";
      };

      checks = {
        default = rawPackage;
        clippy = craneLib.cargoClippy (commonArgs
          // {
            inherit cargoArtifacts;
            cargoClippyExtraArgs = "--all-targets -- --deny warnings";
          });
        fmt = craneLib.cargoFmt {
          inherit src;
        };
      };

      devShells.default = craneLib.devShell {
        checks = self.checks.${system};
        packages = [
          fragpipe.packages.${system}.default
          pkgs.cargo-nextest
          pkgs.rust-analyzer
        ];
      };
    });
}
