{
  description = "josepegea.com static site (Nanoc)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";
    nixpkgs-ruby = {
      url = "github:bobvanderlinden/nixpkgs-ruby";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, nixpkgs-ruby, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
        # Ruby version taken from .ruby-version. nixpkgs is pinned to 24.05
        # (GCC 13) because Ruby 3.1.0 and old native gems (ffi, sassc)
        # fail to compile with GCC 15's C23 default.
        ruby = nixpkgs-ruby.lib.packageFromRubyVersionFile {
          file = ./.ruby-version;
          inherit system;
        };
      in {
        devShells.default = pkgs.mkShell {
          packages = [
            ruby
            pkgs.gcc
            pkgs.gnumake
            pkgs.pkg-config
            pkgs.libffi
            pkgs.libyaml
            pkgs.git
          ];

          shellHook = ''
            # Keep gems local to the project (.bundle/ is gitignored)
            export BUNDLE_PATH="$PWD/.bundle/vendor"
            export GEM_HOME="$BUNDLE_PATH"
            export PATH="$BUNDLE_PATH/bin:$PATH"
          '';
        };
      });
}
