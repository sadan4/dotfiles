{pkgs, ...}: {
	imports = [
		../unstable.nix
		../../../../customPackages
	];
	home = {
		packages = with pkgs; [
			gnumake
			(binutils-unwrapped.override {
				withAllTargets = true;
			})
			# cloc but faster
			tokei
			libtree
			linuxHeaders
			man-pages
			d-spy
			hyperfine
			unstable.claude-code
			cpkg.slop-desktop
			unstable.opencode
			unstable.opencode-desktop
		];
		shellAliases = {
			cloc = "${pkgs.tokei}/bin/tokei";
		};
	};
}
