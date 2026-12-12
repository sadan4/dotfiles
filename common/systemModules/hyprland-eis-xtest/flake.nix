{
	inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

	outputs = {
		self,
		nixpkgs,
	}: let
		systems = [
			"x86_64-linux"
			"aarch64-linux"
		];
		forAll = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
	in {
		packages =
			forAll (pkgs: {
					eis-xtest = pkgs.callPackage ./package.nix {};
					default = self.packages.${pkgs.stdenv.hostPlatform.system}.eis-xtest;
				});

		devShells =
			forAll (pkgs: {
					default =
						pkgs.mkShell {
							inputsFrom = [self.packages.${pkgs.stdenv.hostPlatform.system}.eis-xtest];
						};
				});
	};
}
