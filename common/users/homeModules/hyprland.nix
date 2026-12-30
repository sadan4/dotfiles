{
	pkgs,
	config,
	inputs,
	unstable,
	...
}: let
	slop = unstable.callPackage ../../systemModules/hyprland-eis-xtest/package.nix {};
in {
	imports = [inputs.caelestia-shell.homeManagerModules.default];
	programs.caelestia = {
		enable = true;
		# started from hyprland execs.lua
		systemd.enable = false;
	};
	home = {
		packages = with pkgs; [
			dunst
			waybar
		];
		file = {
			hypr = {
				recursive = true;
				source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos/dotfiles/hypr2";
				target = "./.config/hypr";
			};
			slop-plugin = {
				source = "${slop}/lib/libeis-xtest.so";
				target = ".local/lib/hyprland/libeis-xtest.so";
			};
		};
	};
}
