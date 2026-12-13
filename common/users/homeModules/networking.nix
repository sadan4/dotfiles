{pkgs, ...}: {
	imports = [
		./pinned.nix
		./stable.nix
	];
	home = {
		packages = with pkgs; [
			# parsec-bin
			rustdesk-flutter
			stable.protonvpn-gui
			yaak
			filezilla
		];
	};
}
