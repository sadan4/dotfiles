{pkgs, ...}: {
	home = {
		packages = with pkgs; [
			kitty
		];
		file = {
			kitty = {
				recursive = true;
				source = ../../../../dotfiles/kitty;
				target = "./.config/kitty";
			};
		};
		shellAliases = {
			"icat" = "kitten icat";
			# **N**ew **K**itty
			"nk" = "kitty --detach";
		};
	};
	xfconf = {
		settings = {
			xfce4-keyboard-shortcuts = {
				"commands/custom/<Shift><Alt>Return" = "kitty";
				"commands/custom/<Shift><Alt>Return/startup-notify" = false;
			};
		};
	};
	programs = {
		zsh = {
			# Completion support for kitten
			initContent = ''
				compdef _kitty kitten
			'';
		};
#   	plasma = {
#   		hotkeys = {
#   			commands = {
#   				"kitty" = {
#   					name = "kitty";
#   					key = "Alt+Shift+Return";
#   					command = "kitty";
#   				};
#   			};
#   		};
#   	};
	};
}
