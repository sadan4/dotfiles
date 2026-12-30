{...}: {
	nixpkgs.config.allowInsecurePredicate = pkg: true;
	nixpkgs.config.allowUnfreePredicate = pkg: true;

	imports = [
		../homeModules/utils.nix
		../homeModules/dev
		../homeModules/dev/nix.nix
		../homeModules/scripts
		../homeModules/audio.nix
		../homeModules/git
		../homeModules/hyprland.nix
		../homeModules/nvim.nix
		../homeModules/obsidian.nix
		../homeModules/rofi.nix
		../homeModules/social.nix
		../homeModules/sops.nix
		../homeModules/terminal
		../homeModules/web.nix
		../homeModules/zsh.nix
	];

	home.username = "meyer";
	home.homeDirectory = "/home/meyer";

	# FIXME: enable later
	stylix.overlays.enable = false;

	home.stateVersion = "23.11";
	# Let Home Manager install and manage itself.
	programs.home-manager.enable = true;
}
