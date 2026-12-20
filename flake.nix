{
  inputs = {
    nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1.*";
    helix-extras.url = "https://flakehub.com/f/frectonz/helix-extras/*";
    helix-extras.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      helix-extras,
    }:
    let
      forAllSystems =
        fn:
        let
          systems = [
            "x86_64-linux"
            "aarch64-darwin"
          ];
          overlays = [
            helix-extras.overlays.default
          ];
        in
        nixpkgs.lib.genAttrs systems (
          system:
          fn (
            import nixpkgs {
              inherit system overlays;
            }
          )
        );
    in
    {
      devShells = forAllSystems (
        pkgs:
        let
          helix = pkgs.helix.withConfig {
            servers.nil.enable = true;
            servers.zls.enable = true;

            languages.nix.auto-format = true;
            languages.nix.formatter.command = pkgs.lib.getExe pkgs.nixfmt;
          };
        in
        {
          default = pkgs.mkShell {
            packages = [
              helix
              pkgs.zig
            ];
          };
        }
      );

      formatter = forAllSystems (
        pkgs:
        pkgs.treefmt.withConfig {
          runtimeInputs = [ pkgs.nixfmt-rfc-style ];
          settings = {
            on-unmatched = "info";
            formatter.nixfmt = {
              command = "nixfmt";
              includes = [ "*.nix" ];
            };
          };
        }
      );
    };
}
