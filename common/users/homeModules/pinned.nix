{
	nixpkgs = {
		overlays = [
			(
				pkgs: _: {
					pinned = {
						# removed for having out of date electron
						etcher =
							(import (fetchTarball {
										url = "https://github.com/NixOS/nixpkgs/archive/336eda0d07dc5e2be1f923990ad9fdb6bc8e28e3.tar.gz";
										sha256 = "sha256:0v8vnmgw7cifsp5irib1wkc0bpxzqcarlv8mdybk6dck5m7p10lr";
									})
								{
									inherit (pkgs.stdenv.hostPlatform) system;
									config = {
										permittedInsecurePackages = ["electron-19.1.9"];
									};
								}).etcher;
						flameshot =
							(import (fetchTarball {
										url = "https://github.com/NixOS/nixpkgs/archive/0e6684e6c5755325f801bda1751a8a4038145d7d.tar.gz";
										sha256 = "sha256-6tooT142NLcFjt24Gi4B0G1pgWLvfw7y93sYEfSHlLI=";
									})
								{
									inherit (pkgs.stdenv.hostPlatform) system;
								}).flameshot;
					};
				}
			)
		];
	};
}
