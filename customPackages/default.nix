{
	inputs,
	pkgs,
	...
}: let
	inherit (pkgs) system;
in {
	nixpkgs = {
		overlays = [
			(pkgs: _: {
					cpkg = {
						# discord = pkgs.callPackage ./discord/default.nix { };
						# vesktop = pkgs.callPackage ./vesktop/default.nix { inherit vencord; };
						# vencord = pkgs.callPackage ./vencord/package.nix { };
						frog = pkgs.callPackage ./frog {};
						appimagetool = pkgs.callPackage ./appimagetool {};
						chrome-pak-customizer = inputs.chrome-pak.packages.${system}.default;
						ceserver = inputs.ceserver.flakePackage pkgs;
						dvm = pkgs.callPackage ./dvm {};
						jitwatch = pkgs.callPackage ./jitwatch {};
						slop-desktop = pkgs.callPackage ./slop-desktop {};
					};
				})
		];
	};
}
