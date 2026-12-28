{pkgs, ...}: {
	imports = [
		./plasma.nix
	];
	home = {
		packages = with pkgs; [
			kdePackages.filelight
			kdePackages.ksshaskpass
			kdePackages.kfind
			xsel
			xorg.xkill
			xorg.xprop
			xorg.xwininfo
			xorg.xmodmap
			xdotool
			kdePackages.kcolorchooser
			qalculate-qt
			gnome-disk-utility
			xmacro
			bitwarden-desktop
		];
	};
	xfconf = {
		settings = {
			xfce4-keyboard-shortcuts = {
				"commands/custom/<Primary><Shift>k" = "xkill";
				"commands/custom/<Primary><Shift>k/startup-notify" = false;
			};
		};
	};
	programs = {
		plasma = {
			hotkeys = {
				commands = {
					"xkill" = {
						name = "xkill";
						key = "Ctrl+Shift+K";
						command = "xkill";
					};
				};
			};
		};
	};
}
