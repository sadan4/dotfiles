{
	pkgs,
	inputs,
	...
}: {
	imports = [
		../stable.nix
	];
	home = {
		packages = with pkgs; [
			shotcut
			pinta
			stable.krita
			gimp
			stable.inkscape
			obs-studio
			peek
			screenkey
			jellyfin-desktop
			inputs.transcode.packages.${pkgs.stdenv.hostPlatform.system}.default
		];
	};
}
