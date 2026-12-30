{
	pkgs,
	inputs,
	stable,
	unstable,
	...
}: let
	NAME = "meyer";
in {
	imports = [
		(import ../../systemModules/networkManager.nix {inherit NAME;})
		(import ../../systemModules/sops.nix {inherit NAME;})
		(import ../../systemModules/nixHelper.nix {inherit NAME;})
	];
	users = {
		users = {
			"${NAME}" = {
				isNormalUser = true;
				uid = 1000;
				extraGroups = [
					"wheel"
					"audio"
					"sound"
					"video"
					"render"
					"input"
					"tty"
					"plugdev"
				];
				shell = pkgs.zsh;
			};
		};
	};
	home-manager = {
		useUserPackages = true;
		extraSpecialArgs = {inherit inputs stable unstable;};
		users = {
			"${NAME}" = import ./home.nix;
		};
	};
}
