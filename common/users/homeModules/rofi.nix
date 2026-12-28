{pkgs, ...}: {
	home = {
		packages = with pkgs; [
			rofi
		];
		file = {
			rofi = {
				recursive = true;
				source = ../../../dotfiles/rofi;
				target = "./.config/rofi";
			};
		};
	};
	xfconf = {
		settings = {
			xfce4-keyboard-shortcuts = {
				"commands/custom/<Alt>p" = "rofi -show drun";
				"commands/custom/<Alt>p/startup-notify" = false;
			};
		};
	};
	programs = {
#   	plasma = {
#   		hotkeys = {
#   			commands = {
#   				"rofi" = {
#   					name = "rofi";
#   					key = "Alt+P";
#   					command = "rofi -show drun";
#   				};
#   			};
#   		};
#   	};
	};
}
